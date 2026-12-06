#!/usr/bin/env bash
# test_gate_build.sh - the local gate builds INCREMENTALLY and still builds the
# right thing (CG.SPAWNNOCLEANBUILD).
#
# The gate's build step was `rm -rf build && cmake ... && cmake --build build`
# on every run: 2,412 processes and 119 s measured (eslogger, 2026-12-06) to
# rebuild what had not changed. scripts/gate_build.sh keeps build/ and lets
# CMake and Ninja decide what is stale; CI (an ephemeral runner) passes --clean,
# so a clean checkout is still proven to build on every push.
#
# Five parts, each red on its own:
#   1. every file(GLOB...) source list carries CONFIGURE_DEPENDS, so an added or
#      removed source regenerates the build without anyone re-running cmake;
#   2. the gate runs scripts/gate_build.sh without --clean and never deletes
#      build/; CI runs it with --clean (the one named difference);
#   3. scripts/gate_build.sh, against a stub cmake, keeps build/ when nothing
#      it depends on changed, and wipes it on --clean, a hand-configured cache,
#      an edited CMake file or an edited gate_build.sh;
#   4. a probe project under Ninja reruns cmake when a file joins a
#      CONFIGURE_DEPENDS glob, and (calibration) does not without the flag;
#   5. after the gate's build, a second build of build/ compiles, links and
#      regenerates nothing, and the binaries later steps run are outputs of it,
#      not leftovers.
#
#   bash tests/profiling/test_gate_build.sh [--no-real]   (--no-real skips part 5)
set -euo pipefail

here="${BASH_SOURCE[0]%/*}"
[[ "$here" == "${BASH_SOURCE[0]}" ]] && here=.
cd "$here/../.."
REPO="$PWD"
# shellcheck source=/dev/null
. "${GOH_DIR:-$HOME/Projects/gates_of_heck}/tui/lib.sh"
DIR="$(mktemp -d "${TMPDIR:-/tmp}/cadgoose-gatebuild-XXXXXX")"
trap 'rm -rf "$DIR"' EXIT
REAL=1
[[ "${1:-}" == --no-real ]] && REAL=0

# --- 1. CONFIGURE_DEPENDS on every glob ------------------------------------
bare="$(grep -n 'file(GLOB' "$REPO/CMakeLists.txt" "$REPO"/cmake/*.cmake | grep -v CONFIGURE_DEPENDS || true)"
[[ -z "$bare" ]] || die "a source glob without CONFIGURE_DEPENDS (an added file would not reconfigure): $bare"
grep -q 'file(GLOB_RECURSE COMMON_SOURCES CONFIGURE_DEPENDS' "$REPO/CMakeLists.txt" \
    || die "calibration: the CONFIGURE_DEPENDS scan found no source glob to judge"
ok "every source glob reconfigures on an added or removed file"

# --- 2. the gate keeps build/, CI builds clean -----------------------------
steps="$(grep '^GOH_CI_STEPS=' "$REPO/.gatesrc")"
[[ "$steps" != *"rm -rf build"* ]] || die ".gatesrc's GOH_CI_STEPS still deletes build/ every gate run"
[[ "$steps" == *":bash scripts/gate_build.sh:"* ]] \
    || die ".gatesrc's GOH_CI_STEPS does not build with 'bash scripts/gate_build.sh' (no --clean)"
grep -q 'run: bash scripts/gate_build.sh --clean$' "$REPO/.github/workflows/pr_check.yml" \
    || die "pr_check.yml does not build clean through scripts/gate_build.sh --clean"
ok "the gate builds incrementally; CI builds clean through the same script"

# --- 3. gate_build.sh's keep/wipe decisions, against a stub cmake ----------
fake="$DIR/fake"
mkdir -p "$fake/scripts" "$fake/cmake" "$DIR/bin"
cp "$REPO/scripts/gate_build.sh" "$fake/scripts/"
printf 'project(fake)\n' > "$fake/CMakeLists.txt"
printf '# floor\n' > "$fake/cmake/Floor.cmake"
# The stub: a configure writes the cache from its -D arguments (plus CG_STUB_EXTRA,
# a hand-set option); a build touches the binary. Every call is logged.
cat > "$DIR/bin/cmake" <<'STUB'
#!/bin/bash
printf '%s\n' "$*" >> "$CG_STUB_LOG"
if [[ "$1" == --build ]]; then : > "$2/CadGoose"; exit 0; fi
b=""; while (($#)); do [[ "$1" == -B ]] && b="$2"; shift; done
[[ -d "$b" ]] || mkdir -p "$b"; printf 'CMAKE_BUILD_TYPE:STRING=Release\n%s' "${CG_STUB_EXTRA:-}" > "$b/CMakeCache.txt"
STUB
printf '#!/bin/bash\nprintf "%%s\\n" "$CG_STUB_DESCRIBE"\n' > "$DIR/bin/git"
chmod +x "$DIR/bin/cmake" "$DIR/bin/git"
export CG_STUB_LOG="$DIR/calls" CG_STUB_DESCRIBE=v1.0
gb() { PATH="$DIR/bin:$PATH" bash "$fake/scripts/gate_build.sh" "$@" > "$DIR/gb.log" 2>&1 \
    || { cat "$DIR/gb.log"; die "gate_build.sh $* failed"; }; }
kept() { [[ -f "$fake/build/marker" ]]; }
calls() {  # PATTERN -> n: how many stub calls contain PATTERN
    local line
    n=0
    while IFS= read -r line; do [[ "$line" == *"$1"* ]] && n=$((n + 1)); done < "$DIR/calls"
    ((n)) || cat "$DIR/calls" >&2
    return 0
}

gb
[[ -f "$fake/build/CadGoose" ]] || die "gate_build.sh did not build into build/"
calls "/fake/build -DCMAKE_BUILD_TYPE"; ((n)) || die "gate_build.sh did not configure build/"
: > "$fake/build/marker"
gb; kept || die "an unchanged second run wiped build/ (a full rebuild every gate run)"
calls --build; [[ "$n" == 2 ]] || die "the second run did not build"
calls '-S '; [[ "$n" == 1 ]] || die "an unchanged run configured again (~90 processes for nothing)"
ok "an unchanged run keeps build/, builds, and does not configure"

CG_STUB_DESCRIBE=v1.0-1-gabc1234 gb; kept || die "a new commit wiped build/"
calls '-S '; [[ "$n" == 2 ]] || die "a new commit did not reconfigure (the stamped version would be stale)"
ok "a new commit reconfigures build/ (fresh version) without wiping it"
export CG_STUB_DESCRIBE=v1.0-1-gabc1234

gb --clean; ! kept || die "--clean kept build/"
ok "--clean builds from an empty build/"

: > "$fake/build/marker"
printf 'USE_MIMALLOC:BOOL=OFF\n' >> "$fake/build/CMakeCache.txt"
gb; ! kept || die "a hand-configured cache (an option the gate never set) was kept"
ok "a cache configured by hand is wiped"

: > "$fake/build/marker"
printf 'option(NEW_THING "x" ON)\n' >> "$fake/cmake/Floor.cmake"
gb; ! kept || die "an edited CMake file kept build/ (a changed option() default would stay cached)"
ok "an edited CMake file starts clean"

: > "$fake/build/marker"
printf '# a configure argument changed\n' >> "$fake/scripts/gate_build.sh"
gb; ! kept || die "an edited gate_build.sh kept build/ (a dropped -D would stay cached)"
ok "an edited gate_build.sh starts clean"

: > "$fake/build/marker"
gb; kept || die "a run after a wipe did not settle: build/ was wiped again with nothing changed"
ok "the stamp settles after a clean run"

# --- 4. CONFIGURE_DEPENDS reruns cmake under Ninja (a real probe) ----------
# The probe tests CMake, not this repo, and costs ~300 processes (each cmake run
# forks ~80 children of its own), so it runs once per CMake version: its pass is
# stamped in build/ beside the cache that names that version. What this repo
# owns, the generated glob check in build/, is read on every run.
probe() {  # FLAG -> probe_count: the globbed files the build saw after one was added
    local d="$DIR/probe$1"
    mkdir -p "$d/src/in"
    : > "$d/src/in/a.txt"
    cat > "$d/src/CMakeLists.txt" <<EOF
cmake_minimum_required(VERSION 3.25)
project(probe NONE)
file(GLOB_RECURSE FILES $1 "\${CMAKE_SOURCE_DIR}/in/*.txt")
list(LENGTH FILES n)
file(WRITE "\${CMAKE_BINARY_DIR}/count" "\${n}")
add_custom_target(all_files ALL)
EOF
    cmake -S "$d/src" -B "$d/b" -G Ninja < /dev/null > "$d/log" 2>&1 || { cat "$d/log"; die "probe configure failed"; }
    cmake --build "$d/b" < /dev/null >> "$d/log" 2>&1 || { cat "$d/log"; die "probe build failed"; }
    : > "$d/src/in/b.txt"
    cmake --build "$d/b" < /dev/null >> "$d/log" 2>&1 || { cat "$d/log"; die "probe rebuild failed"; }
    read -r probe_count < "$d/b/count" || true  # the file has no newline
}
cmake_version=""
probed=""
if [[ "$REAL" == 1 && -f "$REPO/build/CMakeCache.txt" ]]; then
    declare -A ver=()
    while IFS='=' read -r key value; do
        [[ "$key" =~ ^CMAKE_CACHE_(MAJOR|MINOR|PATCH)_VERSION: ]] && ver[${BASH_REMATCH[1]}]="$value"
    done < "$REPO/build/CMakeCache.txt"
    cmake_version="${ver[MAJOR]:-}.${ver[MINOR]:-}.${ver[PATCH]:-}"
    [[ -f "$REPO/build/.configure_depends_probe" ]] \
        && { IFS= read -r probed < "$REPO/build/.configure_depends_probe" || true; }
fi
if [[ -n "$cmake_version" && "$probed" == "$cmake_version" ]]; then
    ok "CONFIGURE_DEPENDS under Ninja: probed for cmake $cmake_version (build/.configure_depends_probe)"
else
    probe ""; [[ "$probe_count" == 1 ]] || die "calibration: a plain glob saw the added file without a configure; the probe cannot tell"
    ok "calibration: a plain glob misses an added file"
    probe CONFIGURE_DEPENDS; [[ "$probe_count" == 2 ]] || die "a CONFIGURE_DEPENDS glob did not reconfigure on an added file"
    ok "a CONFIGURE_DEPENDS glob reconfigures on an added file under Ninja"
    if [[ -n "$cmake_version" ]]; then printf '%s\n' "$cmake_version" > "$REPO/build/.configure_depends_probe"; fi
fi

# --- 5. the real build/: nothing left to do, binaries are its outputs ------
if [[ "$REAL" == 1 ]]; then
    [[ -f "$REPO/build/build.ninja" ]] || die "no build/build.ninja: run 'bash scripts/gate_build.sh' first"
    # The generated glob check: each source glob is re-run before every build.
    globs="$REPO/build/CMakeFiles/VerifyGlobs.cmake"
    [[ -f "$globs" ]] || die "build/ has no VerifyGlobs.cmake: an added source would not reconfigure"
    IFS= read -r -d '' verify < "$globs" || true
    for list in COMMON_SOURCES PLATFORM_SOURCES; do
        [[ "$verify" == *"# $list at CMakeLists.txt"* ]] || die "build/'s glob check does not re-run $list"
    done
    ok "build/ re-checks every source glob before it builds"
    # A real second build, not `ninja -n`: a dry run always plans the glob
    # re-check's regeneration and stops there, so it cannot see a dirty edge
    # (calibrated 2026-12-06: a touched source read as clean under -n).
    if ! out="$(ninja -C "$REPO/build" CadGoose CadGooseTests 2>&1 < /dev/null)"; then
        printf '%s\n' "$out"; die "CadGoose or CadGooseTests is not an output of build/ (a leftover binary would run)"
    fi
    if [[ "$out" =~ Building|Linking|Re-running ]]; then
        printf '%s\n' "$out"
        die "an up-to-date build/ still compiles or links (an always-dirty edge: every gate run rebuilds it)"
    fi
    ok "build/ is up to date after the gate's build: a no-change run compiles no TU"
fi
