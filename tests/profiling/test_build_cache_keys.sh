#!/usr/bin/env bash
# test_build_cache_keys.sh — every commit must not change every translation unit's
# compile command, and every compiled language goes through the compiler cache
# (CIP.CADGOOSE). Measured 2026-11-30: CADGOOSE_VERSION (`git describe`, new at
# every commit) was a GLOBAL define, so all 392 TUs missed ccache after any
# commit (248 of 248 Release compiles, 213 missed; 121 s wall, 495 cpu-s), and
# the 144 ObjC++ TUs had no launcher at all. The version is read by one file,
# src/common/app_cli.cpp, so the define is that file's alone.
#
# Configure only (about 3 s), into a temp dir, reusing the gate's own
# FetchContent sources from build/_deps when they are there.
#
#   bash tests/profiling/test_build_cache_keys.sh
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck source=/dev/null
. "${GOH_DIR:-$HOME/Projects/gates_of_heck}/tui/lib.sh"
DIR="$(mktemp -d "${TMPDIR:-/tmp}/cadgoose-cachekeys-XXXXXX")"
trap 'rm -rf "$DIR"' EXIT

args=(-S "$REPO" -B "$DIR" -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_EXPORT_COMPILE_COMMANDS=ON)
for dep in toml11 mimalloc; do
    src="$REPO/build/_deps/$dep-src"
    upper="$(printf '%s' "$dep" | tr '[:lower:]' '[:upper:]')"
    if [[ -d "$src" ]]; then args+=("-DFETCHCONTENT_SOURCE_DIR_$upper=$src"); fi
done
if ! cmake "${args[@]}" > "$DIR/configure.log" 2>&1 < /dev/null; then
    tail -n 20 "$DIR/configure.log"
    die "cmake configure failed"
fi

python3 - "$DIR" <<'PY'
import json
import re
import sys
from pathlib import Path

build = Path(sys.argv[1])
entries = json.loads((build / "compile_commands.json").read_text(encoding="utf-8"))
owner = "src/common/app_cli.cpp"
fails = []

holders = [e["file"] for e in entries if "CADGOOSE_VERSION" in e["command"]]
mine = [f for f in holders if f.endswith(owner)]
others = sorted({f for f in holders if not f.endswith(owner)})
if not mine:  # calibration: the instrument can see the define at all
    fails.append(f"{owner} is compiled without CADGOOSE_VERSION")
if others:
    fails.append(
        f"CADGOOSE_VERSION reaches {len(others)} other TUs (every commit misses the "
        f"compiler cache for each), e.g. {others[0]}"
    )

cache = (build / "CMakeCache.txt").read_text(encoding="utf-8")
m = re.search(r"^CCACHE_PROGRAM:FILEPATH=(.*)$", cache, re.M)
launcher = m.group(1) if m and not m.group(1).endswith("NOTFOUND") else ""
if launcher:
    compiles = uncached = 0
    by_ext: dict[str, int] = {}
    # Ninja (CGS.MAKESTALE): each compile edge is `build OBJ: <LANG>_COMPILER__... SRC`,
    # its indented variables below it, the launcher among them as LAUNCHER.
    edge = None
    def close(e):
        global compiles, uncached
        if e is None:
            return
        compiles += 1
        if not e[1].startswith(launcher):
            uncached += 1
            by_ext[e[0]] = by_ext.get(e[0], 0) + 1
    for line in (build / "build.ninja").read_text(encoding="utf-8").splitlines():
        hit = re.match(r"build \S+\.o: (?:C|CXX|OBJC|OBJCXX)_COMPILER__\S+ \S+\.(c|cpp|mm|m)\b", line)
        if hit:
            close(edge)
            edge = [hit.group(1), ""]
        elif edge is not None and line.startswith("  LAUNCHER = "):
            edge[1] = line[len("  LAUNCHER = "):]
        elif edge is not None and not line.startswith(" "):
            close(edge)
            edge = None
    close(edge)
    if compiles == 0:
        fails.append("no compile edges found in build.ninja (instrument blind)")
    if uncached:
        fails.append(f"{uncached} of {compiles} compiles bypass {launcher}: {by_ext}")
    print(f"✓ {compiles} compile lines read for the launcher")

for f in fails:
    print(f"✗ {f}")
if fails:
    sys.exit(1)
print(f"✓ CADGOOSE_VERSION is {owner}'s alone; {len(entries)} TUs read")
PY
