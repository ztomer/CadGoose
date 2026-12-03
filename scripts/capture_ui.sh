#!/usr/bin/env bash
# capture_ui.sh - the repo's OFFSCREEN capture (GOH_CAPTURE in .gatesrc, CGS.CAPTUREDECL).
#
# Builds the app and has it draw its UI through its own `--render` command
# (include/render_capture.h): the goose through the production Goose::draw and
# CGRenderer into a bitmap, the preferences window laid out and drawn with
# cacheDisplayInRect: but never ordered front. Nothing touches the real screen,
# so no Screen Recording grant and no focus grab are needed, and a frame is
# never the black page a screen grab without the grant gives.
#
# Written into "$GOH_CAPTURE_OUT" (the push gate's capture check judges every
# PNG there): goose-light.png and goose-dark.png (the goose over a light and a
# dark desktop) and preferences-light.png and preferences-dark.png (the window
# follows the system appearance; --scheme stands in for it, CGS.PREFSSCHEME).
#
# The settings the render reads are a fresh fixture directory
# (CADGOOSE_CONFIG_DIR), never the owner's.
#
# The build is the tree's own `build/` (the full gate has just built it in the
# push's export, so this is a no-op there); a tree without one is configured
# first.
#
#   GOH_CAPTURE_OUT=DIR bash scripts/capture_ui.sh
set -euo pipefail

GOH_DIR="${GOH_DIR:-$HOME/Projects/gates_of_heck}"
# shellcheck source=/dev/null
source "$GOH_DIR/tui/lib.sh"

out="${GOH_CAPTURE_OUT:-}"
[[ -n "$out" && -d "$out" ]] || die "capture: GOH_CAPTURE_OUT must name an existing directory"
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
build="$root/build"

work="$(mktemp -d "${TMPDIR:-/tmp/}cadgoose-capture.XXXXXX")"
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/config"

if [[ ! -f "$build/CMakeCache.txt" ]]; then
    info "capture: configuring $build (Release)"
    cmake -S "$root" -B "$build" -G Ninja -DCMAKE_BUILD_TYPE=Release </dev/null >"$work/configure.log" 2>&1 \
        || { tail -20 "$work/configure.log" >&2; die "capture: cmake configure failed"; }
fi
info "capture: building CadGoose"
cmake --build "$build" --target CadGoose --parallel "$(sysctl -n hw.ncpu)" </dev/null >"$work/build.log" 2>&1 \
    || { tail -20 "$work/build.log" >&2; die "capture: the build failed"; }
bin="$build/CadGoose"
[[ -x "$bin" ]] || die "capture: the build produced no binary at $bin"

render() {  # render VIEW SCHEME PNG
    CADGOOSE_CONFIG_DIR="$work/config" "$bin" --render "$3" --view "$1" --scheme "$2" \
        </dev/null >>"$work/render.log" 2>&1 \
        || { tail -20 "$work/render.log" >&2; die "capture: render of $1 ($2) failed"; }
    [[ -s "$3" ]] || die "capture: render of $1 ($2) wrote no PNG"
    ok "capture: $(basename "$3")"
}

render goose light "$out/goose-light.png"
render goose dark "$out/goose-dark.png"
render preferences light "$out/preferences-light.png"
render preferences dark "$out/preferences-dark.png"
