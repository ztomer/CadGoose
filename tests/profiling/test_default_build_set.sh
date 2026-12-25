#!/usr/bin/env bash
# test_default_build_set.sh — a plain `cmake --build` builds only what some gate runs
# (CG.TAUDDISPLAYALL). Measured 2026-12-05 (TA.CADGOOSE verdicts.md V8): the three
# display-only E2E binaries (trail_detection_test, soak_fetch_test, multi_goose_test,
# ctest LABELS requires_display, which every gate's ctest excludes) and the debug probe
# pixel_format_probe (no add_test) sat in `all`, so the release build and the coverage
# build each compiled and linked them for nothing: 14 ninja edges, 19.2 s compile CPU
# cold plus 0.67 s link per build. Their runners build them by name.
#
# The rule, for every EXECUTABLE target the CMake file API reports: if Ninja's `all`
# reaches its artifact (transitively, `ninja -t inputs all`, so a dependency edge that
# pulls an excluded target back in is seen), it is the app or an artifact some enabled
# ctest test without the requires_display label names in its command (a wrapper such
# as `cmake -E env ... <binary>` counts). Every executable left out of `all` must still
# be a Ninja target, buildable by name.
#
# Then the same directory configured as the documented ASan build (build_debug.sh): no
# mimalloc among CadGooseTests' inputs. Two allocators in one process aborted that build
# before main (CG.GOOSEFAULTS1223).
#
# Configure only (about 4 s), into a temp dir, reusing the gate's own FetchContent
# sources from build/_deps when they are there.
#
#   bash tests/profiling/test_default_build_set.sh
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck source=/dev/null
. "${GOH_DIR:-$HOME/Projects/gates_of_heck}/tui/lib.sh"
DIR="$(mktemp -d "${TMPDIR:-/tmp}/cadgoose-buildset-XXXXXX")"
trap 'rm -rf "$DIR"' EXIT

mkdir -p "$DIR/.cmake/api/v1/query"
touch "$DIR/.cmake/api/v1/query/codemodel-v2"
args=(-S "$REPO" -B "$DIR" -G Ninja -DCMAKE_BUILD_TYPE=Release)
for dep in toml11 mimalloc; do
    src="$REPO/build/_deps/$dep-src"
    upper="$(printf '%s' "$dep" | tr '[:lower:]' '[:upper:]')"
    if [[ -d "$src" ]]; then args+=("-DFETCHCONTENT_SOURCE_DIR_$upper=$src"); fi
done
if ! cmake "${args[@]}" > "$DIR/configure.log" 2>&1 < /dev/null; then
    tail -n 20 "$DIR/configure.log"
    die "cmake configure failed"
fi
ninja -C "$DIR" -t inputs all > "$DIR/all_inputs.txt" < /dev/null
ninja -C "$DIR" -t targets all > "$DIR/targets.txt" < /dev/null

python3 - "$DIR" <<'PY'
import json
import re
import sys
from pathlib import Path

build = Path(sys.argv[1])
APP = "CadGoose"  # the product: the default build exists to make it
LABEL = "requires_display"

# Executables, from the file API codemodel (artifact paths relative to the build dir).
reply = build / ".cmake/api/v1/reply"
index = json.loads(next(reply.glob("index-*.json")).read_text(encoding="utf-8"))
codemodel = json.loads((reply / index["reply"]["codemodel-v2"]["jsonFile"]).read_text(encoding="utf-8"))
exes: dict[str, str] = {}
for ref in codemodel["configurations"][0]["targets"]:
    target = json.loads((reply / ref["jsonFile"]).read_text(encoding="utf-8"))
    if target["type"] == "EXECUTABLE":
        exes[target["name"]] = target["artifacts"][0]["path"]

# Gate-run artifacts: every path an enabled, unlabelled ctest test names in its command.
# Read from CTestTestfile.cmake, because a configure-only `ctest --show-only` cannot
# resolve a command whose binary is not built yet.
STR = r'"((?:[^"\\]|\\.)*)"'
gate_args: set[str] = set()
for testfile in build.rglob("CTestTestfile.cmake"):
    if "_deps" in testfile.relative_to(build).parts:
        continue
    text = testfile.read_text(encoding="utf-8")
    commands: dict[str, list[str]] = {}
    props: dict[str, str] = {}
    for line in text.splitlines():
        if line.startswith("add_test("):
            words = re.findall(STR, line)
            commands[words[0]] = words[1:]
        elif line.startswith("set_tests_properties("):
            props[re.findall(STR, line)[0]] = line
    for name, words in commands.items():
        prop = props.get(name, "")
        if re.search(rf'LABELS "[^"]*\b{LABEL}\b', prop) or re.search(r'DISABLED "(TRUE|ON|1)"', prop):
            continue
        gate_args.update(words)

inputs = set((build / "all_inputs.txt").read_text(encoding="utf-8").split())
targets = {line.split(":")[0] for line in (build / "targets.txt").read_text(encoding="utf-8").splitlines()}

fails = []
for must in (APP, "CadGooseTests"):  # calibration: the instrument sees its subject
    if must not in exes:
        fails.append(f"{must} is not an EXECUTABLE in the codemodel (instrument blind)")
    elif exes[must] not in inputs:
        fails.append(f"{must} ({exes[must]}) is not reached by `all` (instrument blind)")
if exes.get("CadGooseTests") and str(build / exes["CadGooseTests"]) not in gate_args:
    fails.append("CadGooseTests is named by no gate test (CTestTestfile.cmake reader blind)")

default, on_demand = [], []
for name, path in sorted(exes.items()):
    if path in inputs:
        default.append(name)
        if name != APP and str(build / path) not in gate_args:
            fails.append(
                f"{name} is built by every plain `cmake --build`, but no gate runs it "
                f"(no enabled ctest test without the {LABEL} label names {path}): "
                "add EXCLUDE_FROM_ALL and build it by name where it runs"
            )
    else:
        on_demand.append(name)
        if path not in targets:
            fails.append(f"{name} is out of `all` and not a Ninja target: nothing can build it")

for f in fails:
    print(f"✗ {f}")
if fails:
    sys.exit(1)
print(f"✓ default build: {', '.join(default)}")
print(f"✓ built by name only: {', '.join(on_demand) or 'none'}")
PY

# The plain build links mimalloc: without that the check below would see nothing.
grep -q 'mimalloc.*\.o$' "$DIR/all_inputs.txt" || die "no mimalloc object in the plain build (instrument blind)"
if ! cmake "${args[@]}" -DCMAKE_BUILD_TYPE=Debug -DENABLE_ASAN=ON > "$DIR/asan.log" 2>&1 < /dev/null; then
    tail -n 20 "$DIR/asan.log"
    die "cmake configure with ENABLE_ASAN=ON failed"
fi
ninja -C "$DIR" -t inputs CadGooseTests > "$DIR/asan_inputs.txt" < /dev/null
if grep 'mimalloc.*\.o$' "$DIR/asan_inputs.txt"; then
    die "ENABLE_ASAN=ON links mimalloc into CadGooseTests: ASan aborts it before main"
fi
ok "ASan build: no mimalloc in CadGooseTests"

# build-debug.sh promises Debug + ASan, and once configured Debug alone (CG.WORKPHASELOSES).
# Its scripts run on copies, with a cmake that only writes down what it is asked.
mkdir "$DIR/scripts" "$DIR/stub"
cp "$REPO"/build.sh "$REPO"/build_debug.sh "$REPO"/build-debug.sh "$DIR/scripts/"
printf '#!/bin/sh\necho "$@" >> "%s/asked.txt"\n' "$DIR" > "$DIR/stub/cmake"
cp "$DIR/stub/cmake" "$DIR/stub/ninja"
chmod +x "$DIR/stub/cmake" "$DIR/stub/ninja"
PATH="$DIR/stub:$PATH" SKIP_DEPS=1 "$DIR/scripts/build-debug.sh" > "$DIR/debug.log" 2>&1 < /dev/null
for want in -DCMAKE_BUILD_TYPE=Debug -DENABLE_ASAN=ON; do
    grep -qe "$want" "$DIR/asked.txt" || die "build-debug.sh does not configure $want: $(cat "$DIR/asked.txt")"
done
ok "build-debug.sh configures Debug + ASan"
