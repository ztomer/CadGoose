#!/usr/bin/env bash
# gate_build.sh - the gate's Release build into build/, kept between runs
# (CG.SPAWNNOCLEANBUILD).
#
# The local gate used to `rm -rf build` first: 2,412 processes and 119 s every
# run (eslogger, 2026-12-06) to rebuild what had not changed. Now build/ is
# kept and Ninja rebuilds what changed; CMake's own regeneration reruns the
# configure when a CMake file changes, and the source globs carry
# CONFIGURE_DEPENDS, so an added or removed source regenerates too. This script
# configures only when build/ has no cache or `git describe` moved (the version
# is stamped at configure time, CMakeLists.txt): a configure is ~90 processes
# even with nothing to do (cmake 4.5 forks ~80 children of its own).
#
# What a kept cache cannot see, the stamp does: build/ is wiped first when the
# cache differs from the one this script left (configured by hand with other
# options), when a CMake file or this script changed (an option() default or a
# dropped -D stays cached otherwise), or when the compiler changed. CI passes
# --clean (an ephemeral runner has nothing to keep), so a clean checkout is
# still proven to build on every push; the release workflow builds clean too.
#
#   bash scripts/gate_build.sh [--clean]
set -euo pipefail

here="${BASH_SOURCE[0]%/*}"
[[ "$here" == "${BASH_SOURCE[0]}" ]] && here=.
cd "$here/.."
ROOT="$PWD"
BUILD="$ROOT/build"
STAMP="$BUILD/.gate_build_stamp"
clean=0
case "${1:-}" in
    --clean) clean=1 ;;
    "") ;;
    *) echo "usage: gate_build.sh [--clean]" >&2; exit 2 ;;
esac

args=(-S "$ROOT" -B "$BUILD" -DCMAKE_BUILD_TYPE=Release)
# Ninja where it is installed (required on macOS, CGS.MAKESTALE); it runs one
# job per core and two more on its own. CI's Linux runner has none and keeps
# CMake's default generator, Make, which needs the core count spelled out.
parallel=(--parallel)
if command -v ninja > /dev/null; then
    args+=(-G Ninja)
else
    parallel+=("$(nproc)")
fi

# inputs VAR: what build/ is configured from, into VAR. The compiler is named by
# the size and mtime of the real clang behind the xcode-select'ed toolchain (a
# /usr/bin/c++ shim keeps its path across an Xcode update); the cache by the
# checksum of the one this script left after its last configure, so a
# configure run by hand with other options reads as different.
inputs() {
    local -n _in=$1
    local dev="" tc="" sums c cache=build/CMakeCache.txt clangs=()
    if [[ "$OSTYPE" == darwin* ]]; then
        dev="$(xcode-select -p 2> /dev/null)" || dev=""
        for c in "$dev/Toolchains/XcodeDefault.xctoolchain/usr/bin/clang" "$dev/usr/bin/clang"; do
            [[ -f "$c" ]] && clangs+=("$c")
        done
        if ((${#clangs[@]})); then tc="$(ls -lnTL "${clangs[@]}")"; fi
    else
        tc="$(type -P c++)" || tc=""
    fi
    [[ -f "$ROOT/$cache" ]] || cache=/dev/null
    sums="$(cd "$ROOT" && cksum scripts/gate_build.sh CMakeLists.txt cmake/*.cmake "$cache")"
    printf -v _in 'dev %s\n%s\nargs %s\n%s\n' "$dev" "$tc" "${args[*]}" "$sums"
}

# slurp FILE VAR: FILE's whole text into VAR (empty when there is no FILE).
slurp() {
    local -n _to=$2
    _to=""
    if [[ -f "$1" ]]; then IFS= read -r -d '' _to < "$1" || true; fi
}

now="" was="" stamped=""
if ((clean)); then
    rm -rf "$BUILD"
elif [[ -d "$BUILD" ]]; then
    inputs now
    slurp "$STAMP" was
    if [[ "$was" != "$now" ]]; then
        echo "build/ was configured from other inputs (cache, CMake files, compiler): building clean"
        rm -rf "$BUILD"
    fi
fi

# The same command CMakeLists.txt stamps the version from.
version="$(git -C "$ROOT" describe --tags --always 2> /dev/null)" || version=""
slurp "$STAMP.version" stamped
if [[ ! -f "$BUILD/CMakeCache.txt" || "$stamped" != "$version" ]]; then
    cmake "${args[@]}"
    inputs now
    printf '%s' "$now" > "$STAMP"
    printf '%s' "$version" > "$STAMP.version"
fi
cmake --build "$BUILD" --config Release "${parallel[@]}"
