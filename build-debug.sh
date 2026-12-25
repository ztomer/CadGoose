#!/usr/bin/env bash
set -euo pipefail

# build-debug.sh — build_debug.sh with AddressSanitizer (Debug + ASan). It has a
# directory of its own: in build-debug/ the next plain build_debug.sh would find
# ENABLE_ASAN in the cache and build with it too.
#
# Usage: ./build-debug.sh [build-dir]   (default: build_asan)

cd "$(dirname "$0")"
dir="${1:-build_asan}"

EXTRA_CMAKE_ARGS="-DENABLE_ASAN=ON ${EXTRA_CMAKE_ARGS:-}" ./build_debug.sh "$dir"
echo "Run with: ASAN_OPTIONS=halt_on_error=1 ./$dir/CadGoose"
