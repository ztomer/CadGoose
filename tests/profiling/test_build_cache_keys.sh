#!/usr/bin/env bash
# test_build_cache_keys.sh — every commit must not change every translation unit's
# compile command, and every compiled language goes through the compiler cache
# (CIP.CADGOOSE). Measured 2026-11-30: CADGOOSE_VERSION (`git describe`, new at
# every commit) was a GLOBAL define, so all 392 TUs missed ccache after any
# commit (248 of 248 Release compiles, 213 missed; 121 s wall, 495 cpu-s), and
# the 144 ObjC++ TUs had no launcher at all. The version is read by one file,
# src/common/app_cli.cpp, so the define is that file's alone.
#
# And a compiler update must miss the cache (CG.CCACHECOMPILERCHECK). On macOS the
# configured compiler is a shim (/usr/bin/c++) an Xcode update does not touch, so
# ccache, reading the shim's mtime, served objects the old clang had built. The
# configure below gets a planted shim whose real compiler is then swapped for
# another of the same size and mtime (Xcode's clang keeps its build date, which is
# older than the install), and the project's own launcher line must miss.
#
# Configure only (about 3 s), into a temp dir, reusing the gate's own
# FetchContent sources from build/_deps when they are there.
#
#   bash tests/profiling/test_build_cache_keys.sh
set -euo pipefail

REPO="$(cd "${BASH_SOURCE[0]%/*}/../.." && pwd)"
# shellcheck source=/dev/null
. "${GOH_DIR:-$HOME/Projects/gates_of_heck}/tui/lib.sh"
DIR="$(mktemp -d "${TMPDIR:-/tmp}/cadgoose-cachekeys-XXXXXX")"
trap 'rm -rf "$DIR"' EXIT

# plant REV: the real compiler behind the shim, one that builds REV into the object.
plant() {
    printf '#!/bin/sh\nexec /usr/bin/c++ -DPLANTED_REV=%s "$@"\n' "$1" > "$DIR/plant/new"
    chmod +x "$DIR/plant/new"
    touch -t 202601010000 "$DIR/plant/new"
    mv "$DIR/plant/new" "$DIR/plant/clang"
}
planted=()
if [[ "$OSTYPE" == darwin* ]]; then
    mkdir "$DIR/plant"
    plant 1
    printf '#!/bin/sh\nexec "%s" "$@"\n' "$DIR/plant/clang" > "$DIR/plant/c++"
    printf '#!/bin/sh\necho "%s"\n' "$DIR/plant/clang" > "$DIR/plant/xcrun"
    chmod +x "$DIR/plant/c++" "$DIR/plant/xcrun"
    planted=("-DCMAKE_CXX_COMPILER=$DIR/plant/c++" "-DXCRUN_PROGRAM=$DIR/plant/xcrun")
fi

args=(-S "$REPO" -B "$DIR" -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_EXPORT_COMPILE_COMMANDS=ON "${planted[@]}")
for dep in toml11 mimalloc; do
    src="$REPO/build/_deps/$dep-src"
    if [[ -d "$src" ]]; then args+=("-DFETCHCONTENT_SOURCE_DIR_${dep^^}=$src"); fi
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
    launchers = set()
    # Ninja (CGS.MAKESTALE): each compile edge is `build OBJ: <LANG>_COMPILER__... SRC`,
    # its indented variables below it, the launcher among them as LAUNCHER.
    edge = None
    def close(e):
        global compiles, uncached
        if e is None:
            return
        compiles += 1
        launchers.add(e[1])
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
    if len(launchers) > 1:
        fails.append(f"the languages do not share one launcher: {sorted(launchers)}")
    (build / "launcher").write_text(sorted(launchers)[0] if launchers else "", encoding="utf-8")
    print(f"✓ {compiles} compile lines read for the launcher")

for f in fails:
    print(f"✗ {f}")
if fails:
    sys.exit(1)
print(f"✓ CADGOOSE_VERSION is {owner}'s alone; {len(entries)} TUs read")
PY

if [[ ! -f "$DIR/launcher" || ${#planted[@]} -eq 0 ]]; then exit 0; fi

# compile VAR: one compile through the project's launcher line, into a cache of this
# test's own; VAR gets "HITS MISSES" of that cache so far.
export CCACHE_DIR="$DIR/ccache"
printf 'int planted_rev() { return PLANTED_REV; }\n' > "$DIR/plant/rev.cpp"
launcher="$(< "$DIR/launcher")"
compile() {
    local -n _stats=$1
    sh -c "$launcher \"\$@\"" sh "$DIR/plant/c++" -c "$DIR/plant/rev.cpp" -o "$DIR/plant/$1.o"
    _stats="$(ccache --print-stats | awk '
        /^(direct|preprocessed)_cache_hit\t/ { h += $2 }
        /^cache_miss\t/ { m = $2 }
        END { print h + 0, m + 0 }')"
}
first="" again="" swapped=""
compile first
compile again
plant 2
compile swapped
info "ccache hits and misses: first $first, same compiler $again, swapped compiler $swapped"
if [[ "$first" != "0 1" || "$again" != "1 1" ]]; then
    die "the planted compiler does not reach the cache as expected (instrument blind)"
fi
if [[ "$swapped" != "1 2" ]] || cmp -s "$DIR/plant/again.o" "$DIR/plant/swapped.o"; then
    die "a changed compiler behind the shim was served the old compiler's object"
fi
ok "a changed compiler behind the shim misses the cache"
