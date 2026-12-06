#!/usr/bin/env bash
# test_run_trail_test.sh — drive tools/profiling/run_trail_test.sh on fakes and
# check the two things it got wrong:
#
#   1. It waited for /tmp/desktop-goose-mcp.sock, a socket the app binds only
#      with MCP on; the trail test talks to the COMMAND socket. The script must
#      wait for the path the binary under test names (`CadGoose --socket-path`).
#   2. Under `set -e`, a failing build or a failing trail test ended the script
#      before step 7, leaving every app it had hidden hidden. The restore must
#      run on every exit, and the script must exit with the test's own status.
#
# Every external command the script reaches is a fake on PATH (osascript logs
# instead of hiding anything; pkill kills nothing), and CG_PROFILE_ROOT points
# it at a scratch tree whose build/ holds a fake app and a fake test binary.
#
#   bash tests/profiling/test_run_trail_test.sh
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SCRIPT="$REPO/tools/profiling/run_trail_test.sh"
FAILURES=0

make_fakes() {   # $1 = scratch dir
    local dir="$1"
    mkdir -p "$dir/bin" "$dir/root/build" "$dir/tmp"
    cat > "$dir/bin/osascript" <<'FAKE'
#!/usr/bin/env bash
# Records what the script asked the desktop to do; changes nothing.
script="$*"
case "$script" in
    *"return appList"*) echo "FakeAppOne, FakeAppTwo" ;;
    *"set visible of p to false"*) echo "hide-all" >> "$FAKE_LOG" ;;
    *"to set visible to true"*)
        app="${script#*tell application \"}"; app="${app%%\"*}"
        echo "restore $app" >> "$FAKE_LOG" ;;
esac
FAKE
    cat > "$dir/bin/clang" <<'FAKE'
#!/usr/bin/env bash
# The Screen Recording probe: "compile" to a binary that reports success.
out=""
while [ $# -gt 0 ]; do
    if [ "$1" = "-o" ]; then out="$2"; shift; fi
    shift
done
printf '#!/bin/sh\nexit 0\n' > "$out"
chmod +x "$out"
FAKE
    # The build is `cmake --build` (Ninja, CGS.MAKESTALE): configure passes, the build
    # exits FAKE_MAKE_RC.
    printf '#!/bin/sh\n[ "$1" = --build ] && exit "${FAKE_MAKE_RC:-0}"\nexit 0\n' > "$dir/bin/cmake"
    # pkill kills nothing; it marks that the old app was "killed", so the one settle that
    # waits for it to go (the sleep after it, before the launch) knows there is nothing to wait for.
    printf '#!/bin/sh\necho pending > "$FAKE_LOG.killed"\nexit 0\n' > "$dir/bin/pkill"
    # The script's settles (1 + 2 + 3 s) and its 1 s socket poll are real time on the desktop
    # and nothing on fakes. A fifth of real time still cost the test ~2.8 s of its ~4.3 s
    # (CG.TAUDTRAILREADY), and any smaller divisor races the fake app's bind under load. So
    # this sleep waits on readiness, never on the clock: it returns at once when the fake
    # socket is up, before the old app is killed, and for the settle right after the kill;
    # otherwise (the socket poll after the launch) it waits for the socket to appear, for at
    # most the second the script itself would sleep. Logged twice: `sleep N` so a settle that
    # stops coming through here is seen, `settle N: WHY` so a timed return is.
    cat > "$dir/bin/sleep" <<'FAKE'
#!/bin/bash
echo "sleep $1" >> "$FAKE_LOG"
if [ -S "$FAKE_SOCK" ]; then
    why="socket up"
elif [ ! -f "$FAKE_LOG.killed" ]; then
    why="before the old app is killed"
elif [ "$(cat "$FAKE_LOG.killed")" = pending ]; then
    echo settled > "$FAKE_LOG.killed"
    why="nothing was killed"
else
    why="the socket did not appear"
    tries="$(awk -v s="$1" 'BEGIN { print int(s * 100) }')"
    while [ "$tries" -gt 0 ]; do
        if [ -S "$FAKE_SOCK" ]; then why="on the socket"; break; fi
        /bin/sleep 0.01   # time-ok: the socket poll's step, bounded by the script's own second
        tries=$((tries - 1))
    done
fi
echo "settle $1: $why" >> "$FAKE_LOG"
FAKE
    cat > "$dir/root/build/CadGoose" <<'FAKE'
#!/usr/bin/env bash
# The app: names its command socket, or binds it and idles.
if [ "${1:-}" = "--socket-path" ]; then echo "$FAKE_SOCK"; exit 0; fi
exec python3 -c 'import socket,sys,time
s=socket.socket(socket.AF_UNIX); s.bind(sys.argv[1]); s.listen(1); time.sleep(60)' "$FAKE_SOCK"
FAKE
    printf '#!/bin/sh\nexit "${FAKE_TRAIL_RC:-0}"\n' > "$dir/root/build/trail_detection_test"
    chmod +x "$dir/bin/"* "$dir/root/build/CadGoose" "$dir/root/build/trail_detection_test"
}

# run_case NAME MAKE_RC TRAIL_RC EXPECT_EXIT
run_case() {
    local name="$1" make_rc="$2" trail_rc="$3" expect="$4"
    local dir rc=0
    dir="$(mktemp -d "${TMPDIR:-/tmp}/cgtt.XXXXXX")"
    make_fakes "$dir"
    : > "$dir/log"
    env -i HOME="$HOME" PATH="$dir/bin:/usr/bin:/bin:/usr/sbin:/sbin" \
        TERM_PROGRAM=ghostty SHELL=/usr/bin/true TMPDIR="$dir/tmp" \
        CG_PROFILE_ROOT="$dir/root" FAKE_LOG="$dir/log" FAKE_SOCK="$dir/cmd.sock" \
        FAKE_MAKE_RC="$make_rc" FAKE_TRAIL_RC="$trail_rc" \
        bash "$SCRIPT" > "$dir/out" 2>&1 < /dev/null || rc=$?
    pkill -f "$dir/cmd.sock" 2>/dev/null || true

    local problems=()
    [ "$rc" -eq "$expect" ] || problems+=("exit $rc, want $expect")
    grep -qx "restore FakeAppOne" "$dir/log" || problems+=("FakeAppOne never restored")
    grep -qx "restore FakeAppTwo" "$dir/log" || problems+=("FakeAppTwo never restored")
    grep -qx "sleep 1" "$dir/log" || problems+=("the settles bypassed the fake sleep (real time)")
    # Every settle returned on a readiness fact, none on the clock (CG.TAUDTRAILREADY).
    [ "$(grep -c '^sleep ' "$dir/log")" -eq "$(grep -c '^settle [0-9.]*: ' "$dir/log")" ] \
        || problems+=("a settle slept on the clock instead of returning on readiness")
    if [ "${#problems[@]}" -eq 0 ]; then
        echo "✓ $name"
    else
        echo "✗ $name: ${problems[*]}"
        sed 's/^/    | /' "$dir/out" | tail -n 15
        FAILURES=$((FAILURES + 1))
    fi
    rm -rf "$dir"
}

# The relaunch into Ghostty must go through `goh launch-app`, never a bare `open`: an app
# started by `open` carries this shell's environment (a ship's GOH_DIR and GOH_SHIP_ITEM
# reached every app it started; GOH.CLEANOPEN). A fake goh records its argv; a fake `open`
# on PATH records any bare use and fails.
run_relaunch_case() {
    local dir rc=0
    dir="$(mktemp -d "${TMPDIR:-/tmp}/cgtt.XXXXXX")"
    make_fakes "$dir"
    : > "$dir/log"
    mkdir -p "$dir/goh/bin"
    printf '#!/bin/sh\necho "goh $*" >> "$FAKE_LOG"\n' > "$dir/goh/bin/goh"
    printf '#!/bin/sh\necho "BARE-OPEN $*" >> "$FAKE_LOG"\nexit 1\n' > "$dir/bin/open"
    chmod +x "$dir/goh/bin/goh" "$dir/bin/open"
    env -i HOME="$HOME" PATH="$dir/bin:/usr/bin:/bin:/usr/sbin:/sbin" \
        TERM_PROGRAM=Apple_Terminal SHELL=/usr/bin/true TMPDIR="$dir/tmp" GOH_DIR="$dir/goh" \
        CG_PROFILE_ROOT="$dir/root" FAKE_LOG="$dir/log" FAKE_SOCK="$dir/cmd.sock" \
        bash "$SCRIPT" > "$dir/out" 2>&1 < /dev/null || rc=$?

    local problems=()
    [ "$rc" -eq 0 ] || problems+=("exit $rc, want 0")
    grep -q "^BARE-OPEN" "$dir/log" && problems+=("a bare open launched Ghostty")
    grep -qx "goh launch-app --new Ghostty -- -e $dir/root/tools/profiling/run_trail_test.sh" "$dir/log" \
        || problems+=("goh launch-app was not asked for a new Ghostty running this script")
    if [ "${#problems[@]}" -eq 0 ]; then
        echo "✓ the Ghostty relaunch goes through goh launch-app"
    else
        echo "✗ the Ghostty relaunch: ${problems[*]}"
        sed 's/^/    | /' "$dir/log" | tail -n 15
        FAILURES=$((FAILURES + 1))
    fi
    rm -rf "$dir"
}

run_case "clean run restores the desktop and exits 0" 0 0 0
run_case "a trail (test exit 10) still restores, and exits 10" 0 10 10
run_case "a failed build still restores, and exits 97" 1 0 97
run_relaunch_case

if [ "$FAILURES" -ne 0 ]; then
    echo "✗ run_trail_test.sh: cases failed: $FAILURES"
    exit 1
fi
echo "✓ run_trail_test.sh: waits on the binary's socket, restores the desktop on every exit"
