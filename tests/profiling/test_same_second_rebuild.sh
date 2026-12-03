#!/usr/bin/env bash
# test_same_second_rebuild.sh - a source changed in the same second as the
# last build is rebuilt (CGS.MAKESTALE).
#
# Seen 2026-12-02 (CGS.CAPTUREDECL lane): with the Unix Makefiles generator a
# source restored within the same second as a build was not rebuilt, and the
# stale binary ran until the file was touched. macOS ships GNU Make 3.81, which
# compares whole-second mtimes: a source and its target stamped in one second
# look up to date. Ninja compares nanosecond mtimes. So on a macOS host the
# configure refuses a Makefiles generator (CMakeLists.txt), and every build of
# this repo -- the gate's included -- is Ninja.
#
# Three parts, each red on its own:
#   1. calibration: a two-file project under Unix Makefiles goes STALE here
#      (the instrument can see the defect; macOS only, where it lives);
#   2. the same project under Ninja reflects the change;
#   3. this repo's configure refuses Unix Makefiles on macOS, fast and named.
#
# The "same second" is made, not raced: after the build the source gets new
# content and an mtime inside the second the binary was written, after it.
#
#   bash tests/profiling/test_same_second_rebuild.sh
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck source=/dev/null
. "${GOH_DIR:-$HOME/Projects/gates_of_heck}/tui/lib.sh"
DIR="$(mktemp -d "${TMPDIR:-/tmp}/cadgoose-samesecond-XXXXXX")"
trap 'rm -rf "$DIR"' EXIT
HOST="${CG_HOST_OS:-$(uname -s)}"

mtime_ns() {  # FILE -> mtime in nanoseconds
    if [[ "$HOST" == Darwin ]]; then
        local f
        f="$(stat -f %Fm "$1")"  # seconds.nanoseconds
        printf '%s%s\n' "${f%.*}" "$(printf '%-9s' "${f#*.}" | tr ' ' 0)"
    else
        stat -c %.9Y "$1" | tr -d .
    fi
}

set_mtime_ns() {  # FILE NS
    local s=$(( $2 / 1000000000 )) n
    n="$(printf '%09d' $(( $2 % 1000000000 )))"
    if [[ "$HOST" == Darwin ]]; then
        touch -d "$(date -r "$s" -u +%Y-%m-%dT%H:%M:%S).${n}Z" "$1"
    else
        touch -d "@$s.$n" "$1"
    fi
}

# probe GENERATOR -> prints what the rebuilt binary says after a same-second edit
probe() {
    local gen="$1" d
    d="$DIR/$(printf '%s' "$gen" | tr ' ' _)"
    mkdir -p "$d/src"
    printf 'cmake_minimum_required(VERSION 3.25)\nproject(probe C)\nadd_executable(probe main.c)\n' \
        > "$d/src/CMakeLists.txt"
    printf '#include <stdio.h>\nint main(void){puts("old");return 0;}\n' > "$d/src/main.c"
    cmake -S "$d/src" -B "$d/b" -G "$gen" < /dev/null > "$d/log" 2>&1 \
        || { tail -n 20 "$d/log"; die "$gen: configure failed"; }
    cmake --build "$d/b" < /dev/null >> "$d/log" 2>&1 || { tail -n 20 "$d/log"; die "$gen: build failed"; }

    local bin_ns sec frac
    bin_ns="$(mtime_ns "$d/b/probe")"
    sec=$(( bin_ns / 1000000000 )); frac=$(( bin_ns % 1000000000 ))
    (( frac < 999999000 )) || die "$gen: the binary was stamped in the last microsecond of a second; rerun"
    printf '#include <stdio.h>\nint main(void){puts("new");return 0;}\n' > "$d/src/main.c"
    # Inside the binary's second, after the binary.
    set_mtime_ns "$d/src/main.c" $(( sec * 1000000000 + (frac + 1000000000) / 2 ))
    (( $(mtime_ns "$d/src/main.c") / 1000000000 == sec )) || die "$gen: could not stamp the source in the build's second"

    cmake --build "$d/b" < /dev/null >> "$d/log" 2>&1 || { tail -n 20 "$d/log"; die "$gen: rebuild failed"; }
    "$d/b/probe" < /dev/null
}

if [[ "$HOST" == Darwin ]]; then
    got="$(probe "Unix Makefiles")"
    [[ "$got" == old ]] \
        || die "calibration: Unix Makefiles rebuilt a same-second edit (says '$got'); the instrument no longer sees the defect"
    ok "calibration: Unix Makefiles runs the stale binary after a same-second edit"
fi

got="$(probe Ninja)"
[[ "$got" == new ]] || die "Ninja ran a stale binary after a same-second edit (says '$got')"
ok "Ninja rebuilds a same-second edit"

if [[ "$HOST" == Darwin ]]; then
    if cmake -S "$REPO" -B "$DIR/repo" -G "Unix Makefiles" < /dev/null > "$DIR/repo.log" 2>&1; then
        die "this repo configured under Unix Makefiles on macOS; its builds can run a stale binary"
    fi
    grep -q "CGS.MAKESTALE" "$DIR/repo.log" \
        || { tail -n 20 "$DIR/repo.log"; die "the Makefiles configure failed for another reason"; }
    ok "this repo refuses Unix Makefiles on macOS"
fi
