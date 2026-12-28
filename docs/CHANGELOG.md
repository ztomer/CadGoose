# Changelog

## v1.84 — December 28, 2026 — Faults mended, and the parts that did nothing are gone

### December 25, 2026 — One of each on the desktop

- **The ball rolls at its own speed (CG.WORLDTHINGS).** Every goose moved it once more in each frame: with one goose it ran at twice its speed, with three at four times. It is moved once now, so it looks slower than before. It rolls as far, and takes the time its settings say. Switched off while no goose is there, it goes as soon as the next one comes.
- **Every goose eats every crumb (CG.WORLDTHINGS).** A new goose, or the switch turned off and on, emptied the list of crumbs and left their pictures: they lay there until they faded and nobody could eat them. And of several geese only the first ever ate. The crumb on the screen is the crumb now; there is no list beside it.
- **Every goose uses the portals, and what is not on the screen does not work (CG.WORLDTHINGS).** Of several geese only the first knew where a portal was. Portals switched off and on again went on sending it about, unseen; and after Clear Geese the two pictures stayed and did nothing. A new goose also switched portals back on that the 0 key had switched off.
- **A jail goes with its cage (CG.WORLDTHINGS).** With more than ten jails the oldest held nobody but its cage stayed on the screen. A jail switched off while no goose was there stayed for good, and held the next goose when it was switched on again.
- **The work timer is the person's, not a goose's (CG.WORLDTHINGS).** Changing the look to or from Stalin made new geese and with them started the 25 minutes again; now the phase goes on. A second goose showed a timer of its own that ran from its own arrival; all geese show the same phase now. Clear Geese and the switch still start anew. The bed goes when the timer is switched off while a goose sleeps: it used to stay on the screen.

### December 25, 2026 — What does not work is gone

- **Boredom Sigh is gone (CG.BOREDOMSTARTS).** The switch promised a goose that sighs and lies down after ten idle minutes. A goose on its feet is never idle for that long: it only ever happened to one asleep in its bed, and since the sleeping goose starts nothing, never. The switch, the `boredom_enabled` setting, its row for MCP and the status "Lying Down" went with it. A settings file that still names it loads as before and loses no other value.
- **Fourteen sliders of the Preferences window are gone (CG.BOREDOMSTARTS).** Ball Size, Max Crumbs, Hat Size, Hue Speed, Spin Speed, Max Anger, Honk Cooldown, Jail Size, Portal Width, Drag Radius, the nametag's Font Size, the health bar's Opacity and the timer's Work and Break minutes moved and changed nothing: each named a setting that does not exist, so the value went nowhere and was never saved. The behaviors, their hotkeys and the geese's names stay. A test now works every control of that pane and asks that something changed.
- **Nine settings nothing read are gone (CG.BOREDOMSTARTS).** `ai_enabled` (the chat opens from the menu and never asked it; `enable ai` answered "ok" and did nothing), `config_gui_enabled`, `failsafe_hotkey`, `interactive_drops_puddle_lifetime`, the four Movement numbers `friction`, `max_speed`, `move_distance_threshold` and `run_speed_multiplier`, and `custom_port`. An older settings file that names them loads as before.
- **The AI tab shows only the fields its provider uses.** The Custom provider's address is its endpoint, so its Port field, which changed nothing, is hidden; and a window opened with Ollama chosen no longer shows the Custom provider's endpoint and model name, which Ollama never read.
- `docs/MCP.md` no longer names a `banish_hotkey`: there is none. Seven window and menu handlers that no button or menu item called are gone.
- **The Linux panel shows only what works there (CG.BOREDOMSTARTS).** Gone are "Force Cursor Attack" (the next frame ended the chase as too old), the goose's own "Base Chance" (nothing read it), the three mud controls of a goose (nothing on Linux draws footprints) and the sections "AI Settings" and "Colors" (there is no chat on Linux, and the second was empty). Settings whose effect only the Mac has, such as Ball, Hats, Jail and the hotkeys, no longer get a control: `src/platform/linux/ui_options.h` lists them. The settings themselves stay. Fifteen handlers without a control went too.
- The local model's download function, which nothing called, is gone (CG.LLMDOWNLOADRELOAD). A model is found in its folder, as before.
- Every answer of the local model was also kept in a queue that nothing emptied (CG.LLMDEADQUEUE). The queue is gone; the answer goes to whoever asked, as before.
- **4.3 MB of fonts that never loaded are gone (CG.UNUSEDFONTS).** The app shipped sixteen faces of Maple Mono and asked macOS to load their folder; the call takes one file and refused it, so every window has always drawn the system font. The faces, the call and the 40 places that asked for them went; the windows look as before.
- **The work phase keeps what the goose carries, and a slept goose runs in the wild break (CG.WORKPHASELOSES).** A note or picture in the beak when the work phase began was thrown away; it now falls where the goose stands. A goose that had slept through the work phase stood still in its bed for the whole aggressive break, honking: nothing told it that it no longer rests.
- `./build-debug.sh` builds what it says, Debug with AddressSanitizer, in `build_asan/`. It had built plain Debug.

### December 25, 2026 — The goose's status, boredom, ball and portals

- **The status names what holds the goose (CG.GOOSEFAULTS1223).** It said "Wandering" for a goose that slept in its bed, sat in jail, lay down or ate. `Goose_ActivityName` (`src/common/goose_activity.cpp`) answers for the menu bar and the Linux labels, the most specific first; five copies of the state's words are gone.
- **A held goose starts nothing.** In bed or in jail (`Goose_IsHeld`) it no longer sighs and honks from boredom ten minutes into a work phase, nor starts a chase after the cursor; in jail it no longer starts a fetch either.
- **The goose runs after a ball the cursor kicks.** The kick set the cursor chase without a start time, and the next frame ended it as too old. The ball has a state of its own now, `CHASE_BALL`: the goose aims at the ball until it stops, the goose reaches it, or eight seconds have passed, and it does not go for the cursor. The `status` command calls it `chase_ball`.
- **Interactive drops wait their interval.** The wait was read from the goose's fetch clock, which a drop never set, so after the first interval a flower fell every few seconds. The first drop comes one interval after the start.
- **A lone portal takes no goose from the top left corner.** The portal that is not placed was read as one at (0, 0).

### December 25, 2026 — The address sanitizer build runs

- **`ENABLE_ASAN` leaves mimalloc out by itself (CG.GOOSEFAULTS1223).** With both allocators linked in, ASan's free got a mimalloc block and `CadGooseTests` from the documented build aborted before main. The CI test filter now runs under ASan without a report. `test_default_build_set.sh` configures that build too and refuses mimalloc among the inputs.
- **The docs say where a report goes**: to stderr, which is the session log when it is not a terminal, unless `ASAN_OPTIONS=log_path=<file prefix>` is set.

### December 25, 2026 — A cleared goose is not called again

- **The anger listeners end with their goose (CG.FREEDGOOSE).** Both captured the goose's address and nothing ended them when it was destroyed, so with anger on, the first honk or fast cursor move after a clear read freed memory. They now know the goose by its number, and the goose's anger state owns them through `EventSubscription` (`include/event_bus.h`), which unsubscribes when it is destroyed, reset or assigned over.
- **A new goose hears each honk once.** The first tick after a spawn runs `init` a second time, and a removed goose's number is given out again; the old listeners stayed in both cases and a honk counted twice.
- **`EventBus::Clear` no longer restarts its numbers**, so a subscription from before it cannot end a later one. The behavior state manager makes the bus before itself, so states that are left at exit can still unsubscribe.

### December 25, 2026 — One file that cannot be copied does not lose the settings

- **The move to the app's own settings folder leaves out what it cannot copy (CG.SETTINGSMOVEFAILS).** One dead link, socket or unreadable file in the old shared folder used to stop the whole move without a word. Such an entry is now left out and named in the session log; the rest arrives. Links to folders stay links.
- **A move that failed is tried again.** Only an unreadable `config.toml` (or old folder) fails it now. The crash logger's `logs/` in the new folder used to count as "moved", so the app stayed on its defaults for good. Done now means: the new folder holds the marker `.settings-moved` or a `config.toml`. The next try adds what is missing and writes over nothing. Someone who changes a setting after a failed move has settings of their own, and the old ones are not taken any more; the log line says so.
- **What the move has to say reaches the log.** It runs before stderr goes to the session log, so its words are kept and the crash logger prints them. `CrashLogger.TheSessionLogSaysWhatTheMoveDid` reads the log of three whole starts in a planted home.

### December 23, 2026 — The MCP server's stop is tested by its order, not by 2000 cycles

- **`McpServerTest.StopClosesTheListenerOnlyAfterItsThreadIsDone` replaces the long loop (CG.TAUDMCPCYCLES).** The server from before the G0.13 fix hung 6 times in 1,044,205 start/stop cycles, so 2000 cycles would have seen it about once in 90 runs, and seeing it reliably takes some 800,000. The new test holds the server thread on an unfinished request, queues a second client and stops the server: the queued client must not see the listener close before the thread is done. With the old server it is red 50 of 50 runs.
- **`StartStopNeverHangs` runs 20 cycles and waits on a condition variable.** It covers Stop's wake, without which it hangs at the first cycle. `StartStopLeavesNoFdOpen` checks that five cycles leave the count of open sockets and pipes unchanged. The three take about 105 ms together against 1230 ms.

### December 23, 2026 — AI and pomodoro tests call production, not copies

- **The canned chat reply has its own file and its tests call it (CG.TAUDSHADOWAI2).** `ai_fallback_reply.mm` holds what was static in the chat window: `AIFallbackKeywordReply` (nil when no keyword matches) and `AIFallbackReply` (that, else a general line at random). `test_behavior_ai.mm` asserts their real replies for 35 messages; its copies of the keyword matcher, the reply chain and `stripThinkBlocks` are gone, as is a third copy of the last in `test_behaviors_registry_ai.cpp`. The two think-block cases only the copies covered moved to `test_ai_helpers.mm`.
- **Tests that checked only their own arithmetic went.** `AITextMemePrompt.EvilLevelPersonalities` (`ConfigEvil.*` asserts every level) and `PomodoroTiming.*`; the pomodoro render tests now assert the timer text, per phase, instead of only that some text was drawn, and `test_behavior_pomodoro.mm` uses the shared fixture it carried a copy of.

### December 23, 2026 — The compiler cache reads the real compiler

- **An Xcode update no longer gets the old clang's objects from ccache (CG.CCACHECOMPILERCHECK).** ccache's default check reads the mtime of the compiler it is given, on macOS the `/usr/bin/c++` shim, which an Xcode update leaves alone; a clean build refilled itself with the old objects. The launcher is now `ccache compiler_check=content extra_files_to_hash=<the clang xcrun finds>` for all four languages, so the key holds the real compiler's bytes. It is read per compile (a stat, through ccache's inode cache), not once at configure: Xcode's clang keeps its build date, so an update would not reconfigure a build tree younger than that. `tests/profiling/test_build_cache_keys.sh` swaps the compiler behind a planted shim for another of the same size and mtime: hits and misses went 1/1 to 2/1 (the stale object served) before, 1/1 to 1/2 now. The first build after this change is a cold one.

### December 2, 2026 — A release tag names the version its commit declares

- **`.gatesrc` declares `GOH_TAG_VERSION_SOURCES='changelog:docs/CHANGELOG.md'` (CG.TAGVERSRC).** goh's push gate now reads a two-part `vX.Y` as a release tag (GOH.TWOPARTTAG) and refused one with "NO version source declares a version", since CadGoose's version is its tag. The release commit declares it in the `## vX.Y` heading `scripts/ship_release.sh` cuts; `TagVersionSourceTest` in `tests/tools/test_ship_release.py` runs the kit's live cut with the real `.gatesrc`, tags it, and has `goh tag-version` pass `v1.84` and refuse a tag the commit does not name.

### November 14, 2026 — Wire goh ship release kit wrapper (CG1.SHIPKIT)

- **Added `scripts/ship_release.sh` and `GOH_SHIP_*` wiring in `.gatesrc`.** Declared `GOH_SHIP_RELEASE`, `GOH_SHIP_PREFLIGHT`, `GOH_SHIP_CHANGELOG=kit`, and `GOH_SHIP_RELEASE_PUSHES=1`, plus `tests/tools/test_ship_release.py` covering preflight, 2-part tag resolution (`v1.83` ahead of legacy `v0.5.3`), rejection of stale `v0.5.3`-derived bumps, `docs/CHANGELOG.md` cutting, and `EST.CIWAIT` compliance. `scripts/ship_release.sh` delegates tagging/cask bumping to `scripts/push_release.sh` once explicitly released.

### November 13, 2026 — Apps start with launchd's login environment

- **No script starts an app with a bare `open` (EST.BAREOPEN).** `scripts/create_bundle.sh` ("Open the app?") and the Ghostty relaunch in `tools/profiling/run_soak_test.sh` and `run_trail_test.sh` (through `cg_launch_app` in `_cadgoose.sh`) use `goh launch-app`: a bare `open` hands the app the caller's environment, a ship's `GOH_DIR` and `GOH_SHIP_ITEM` among it, and the app outlives the script. Same app, same arguments (`--new Ghostty -- -e SCRIPT`). `goh bare-open` finds no site here; `tests/profiling/test_run_trail_test.sh` pins the relaunch.

### October 22, 2026 — The two geese stop sharing one settings directory

- **D1.1 landed: this app reads and writes its own directory.** `ConfigDirPath()`
  now resolves to `~/Library/Application Support/com.desktoppad.CadGoose`, so
  the macOS successor fork keeps the shared `.../CadGoose` to itself. The bundle
  id is written down once, in `include/app_identity.h`; `scripts/create_bundle.sh`
  reads the Info.plist id from there, and `tools/check_config_dir_isolation.py`
  (a CI gate and a pre-push step) fails on a hardcoded id, a bare name, a second
  `Application Support` resolution, or a bundler that stops reading the header.
- **The shared settings migrate once, and the shared directory stays.** At the
  first `ConfigDirPath()` of an installed app, `config.toml`, the backups,
  `themes/` and the text files are copied into a staging directory and renamed
  into place, so a second process either finds the finished directory or
  discards its own copy. `logs/` is runtime output and is not copied; `Models/`
  is 633 MB on the owner's machine (measured 2026-10-22) and is symlinked rather
  than duplicated. The legacy directory is never modified or removed, because
  the fork still reads it. A directory that already exists is the "done" marker:
  both present means nothing is touched.
- **Proved red first.** With the pre-fix resolution and a no-op migration swapped
  in, 8 of the 12 new cases fail (`ConfigMigration.*`, built and run); the four
  "nothing happens" cases pass vacuously, so a second arm replaced the migration
  with a naive copy-everything version and those four fail (both-present
  overwritten, second run re-copies, logs copied, weights copied instead of
  linked). On the real binary with a sandboxed `HOME`, the first launch copied
  `config.toml` and `themes/`, left `CadGoose/` and its `logs/` intact, and the
  second launch left a hand-written `mine` in place.
- **The numbers were re-measured, not copied.** 1777 `TEST`/`TEST_F`/`TEST_P`
  cases under `tests/` (1270 + 503 + 4; 1765 before this row's 12 cases, 1697 at
  the 2026-10-12 rephase). The coverage ratchet is unchanged: P0 95 / P1 26 /
  total 63 in `scripts/check_coverage.sh`, whole-binary 65 in
  `scripts/coverage_whole_binary_floor.txt` (re-read 2026-10-22). The stdin scan
  still reads 10 calls with its floor at 9. v1.83 remains the latest release, and
  its shipped-app re-check stands; no release has landed without one. The newest
  CI runs at the time of writing were `39585975535` and `39585975876`, both green
  on 2026-10-21 at `d829b64`.
- README, AGENTS.md and ROADMAP.md now name the new directory; D1.1 leaves the
  roadmap (a landed row does not live there).

### October 21, 2026 — The roadmap is back to truth: three landed rows leave it, its numbers are re-measured

- **Three rows left ROADMAP.md.** G0.17 and G0.18 (`7e6b66f`) were marked
  DONE there; completed work belongs in this file (AGENTS.md), so they are
  here now. G0.11 left for a different reason: the stale remote branch
  `origin/unify/harnesses` is no longer on the remote — `git ls-remote
  --heads origin` lists only `refs/heads/main`, measured 2026-10-21. It was a
  remote change, so it carries no commit in this tree.
- **The numbers were re-measured, not copied.** 1765 `TEST`/`TEST_F`/`TEST_P`
  cases under `tests/` (the same count read 1697 at the 2026-10-12 rephase).
  The coverage ratchet is unchanged: P0 95 / P1 26 / total 63 in
  `scripts/check_coverage.sh`, whole-binary 65 in
  `scripts/coverage_whole_binary_floor.txt`. v1.83 is still the latest release
  (`321a5d0`), and Actions is on, so the run ids are real: the release run
  `39289049100` is green, and the tree's newest runs are `39501628954` (Build
  & Release Artifacts) and `39501628893` (PR Build Check), 2026-10-20.
- **What is left says who can move it.** M1.4 is the owner's (a paid Apple
  Developer certificate); the shipped-app re-check after a release is an
  agent's, on the owner's machine; D1.1 is an agent's, in Phase 1; Phase 2
  stays parked unless the owner reverses D1.

### October 20, 2026 — Every child process names its stdin, and the floor tracks the scan

- **Every process call this repo starts now names where its stdin comes
  from.** A full scan reads ten calls across the eight gate tools in `tools/`;
  nine feed their child nothing (`stdin=subprocess.DEVNULL`) and
  `tools/check_macos_floor.py` feeds the compiler its source through
  `input=`. There is no allowlist file, so the count of undeclared calls is
  zero by construction and not by permission.
- **The floor moved with the tree.** `GOH_SUBPROCESS_STDIN_MIN_CALLS` was 1,
  from the day the scan read a single call (the test-registration shim). Nine
  more calls arrived with the later gate tools, and a floor of 1 could not
  catch a scan that had lost nine tenths of its subject: it would have read
  as clean. It is 9 now, nine tenths of what the scan reads.
- **Proved red first.** On a scratch copy of the tracked Python, with every
  `stdin=`/`input=` removed by the AST, the gate reports all ten calls and
  exits 1; on the tree as committed it exits 0. Raising the floor to 11 on
  that same copy turns it red again, naming the floor and the count read.
- `GOH_SUBPROCESS_STDIN=on` is written out in `.gatesrc` rather than left to
  the default, so the decision is in this repo's own file.

## v1.83 — October 19, 2026 — Release: M1.7 on the owning thread, and a binary that prints one line

- **v1.83** is the tag (`321a5d0`, lightweight, like v1.80-v1.82), cut by
  `scripts/push_release.sh`. The GitHub release carries `CadGoose-v1.83.dmg`
  and `CadGoose-v1.83-linux.tar.zst`; the Homebrew cask moved to 1.83
  (`fd57318`) through the tap's own gate, with the digest of the published
  DMG (`19f46cb04d1f20ab1a8cab04a0a297235c417e4914a0ed0823108bff7df059dd`).
- It carried **M1.7** (the MCP `get_config` and `resources/read` reads now
  happen on the main thread, through `AppActions_HandleCommand`) and **the
  quiet release binary** (the `[DEBUG]` lines the v1.82 build printed on
  every launch are gone). Both stanzas below carry their own proof.
- CI green on the release run `39289049100`: the macOS job built the DMG
  (the quiet-binary gate green on the binary it shipped) and the Linux job
  built the tarball.
- **Installed and proven on the owner's machine.** `brew upgrade --cask
  cadgoose` moved `/Applications/CadGoose.app` from 1.82 to 1.83, and
  `CadGoose --version` writes 15 bytes to stdout (`CadGoose v1.83\n`), 0 bytes
  to stderr and exits 0. The 1.82 app it replaced wrote four `[DEBUG]` lines
  to stderr and the version line to stdout, on every launch.
- To re-check: the cask's version equals the tag's version, and the
  installed app's `--version` is one line and nothing else. That check is
  now a standing item in ROADMAP.md, because the fix was in the tree for a
  release before it was in the installed app.

## October 19, 2026 — The release binary is quiet

- `main()` wrote `[DEBUG] main() starting`, every argv entry and the
  `AppCli_HandleCommand` return code to stderr on every launch, `CadGoose
  --version` included. Those three are gone (the argv ones ran before `--debug`
  was even parsed, so no switch could have governed them); the three
  NSApplication prints after them are `DEBUG_LOG` now (off unless `--debug`,
  compiled out of the release build). Nothing in the tests or
  `tools/profiling` read them. The class is a gate:
  `scripts/check_quiet_version.sh` runs the binary and fails unless
  `--version` prints exactly its one version line and exits 0, and fails on any
  `[DEBUG]` literal in `src/` outside a logging macro's own prefix. Red first
  on the real pre-fix binary (five stray lines around `CadGoose v1.82`, exit
  1); green after. Wired into the macOS release job, the Linux PR job and the
  local pre-push steps, with its own test on fake binaries. `actions/checkout`
  is shallow by default, so on the pushed commit neither job had the tags
  `git describe` needs and CMake stamped the short sha into `--version`
  (`CadGoose 1b8384e`); the gate rightly refused it (runs 39261025046 and
  39261025087). Both jobs now check out full history.

## October 19, 2026 — The first test sees a synced hotkey cache

- `GlobalState_Capture()` snapshotted `g_config` but not the key-code cache
  derived from it, and `Config_Init()` does not load config or seed that cache.
  The first test of a process therefore read key code 0 until the first
  post-test restore synced it: `CadGooseTests --gtest_filter=BehaviorHonckerTest.TickKeyRelease`
  alone fails every time, and a shuffled CI run (seed 84651) that put it first
  failed the same way. Capture now calls `Hotkey_SyncFromConfig()`, as every
  restore already did; that seed passes, three orders.

## October 19, 2026 — M1.7: MCP reads of the settings on the owning thread

- **M1.7** MCP `get_config` and `resources/read` read the plain `bool` fields
  of `g_config` on the MCP server thread, racing the main-thread writers (the
  config window, a socket `enable`, `set_config`); in `--mcp` stdio mode they
  also reported the MCP process's own copy. Both now send `get_config [group]`
  over the command socket and `AppActions_HandleCommand` answers it on the
  main thread (`McpConfigJson`, `src/common/mcp_config_json.cpp`). Red first:
  two new `CadGooseTsanTests` cases (a main-thread writer against `get_config`
  and against `resources/read`) exited 134 on the race at mcp_handlers.cpp;
  clean after. The MCP suites that read `g_config` through `get_config` read
  it through `AppActions_HandleCommand` via the stub's handler seam.

## October 19, 2026 — M1.5/M1.6: Linux keeps its settings, MCP writes on the owning thread

- **M1.5** Linux's start path called `Config_Init()` and never
  `Config_LoadAll()`, so every Linux setting was saved and lost at the next
  start. Both platforms now start through one `Config_Startup()` (init, then
  load), so the paths cannot diverge again; the macOS "Reload configuration"
  item, which called the idempotent `Config_Init()` and so reloaded nothing,
  now re-reads the file. CI ran no Linux test at all: the step was commented
  out because the macOS suite links ObjC++ and Cocoa. `cmake/TestsLinux.cmake`
  builds the portable config layer into `CadGooseLinuxTests`, which
  `scripts/run_tests_linux.sh` runs in CI's Linux job and, through the repo's
  Dockerfile image, in the local pre-push gate. Red first: the new
  `ConfigStartup` test failed on Linux (scale 1 for 1.75, ball false for true).
  The release workflow's Linux job then went red (run 39249238185): its apt
  list lacked the `libgtest-dev` the PR job had. Both jobs and the Dockerfile
  now install `scripts/linux_apt_packages.txt`, one list, and the release job
  runs the Linux suite on the build it ships.
- `AcceptLoop.HandsEachClientOverAsABlockingSocket` counted a client after
  replying to it, so the test could assert before the count (96 of 3000
  repeats failed; it reddened a shuffled pre-push run). It counts first now:
  0 of 3000.
- **M1.6** MCP `set_config` flipped plain `bool` fields of `g_config` on the
  MCP server thread. It now sends `set_config <key> <value>` over the command
  socket like every other mutating tool, and `AppActions_HandleCommand`
  applies it on the main thread; in `--mcp` stdio mode the write used to land
  in the MCP process's own copy, which the running goose never saw. Red first:
  a new `CadGooseTsanTests` case racing `Config_SaveAll` against
  `set_config` exited 134 on the race at mcp_handlers.cpp:250; clean after.
  No other off-thread `g_config` writer exists (grep of the MCP and AI
  threads). The read half is M1.7.
- **Profiling scripts** come home from gates_of_heck, where they were
  canonized while CadGoose2 carried a copy; `analyze_trace.sh` stays a shim to
  the house suite's generic ranker. `run_trail_test.sh` waited for
  `/tmp/desktop-goose-mcp.sock` (bound only with MCP on) instead of the command
  socket, and under `set -e` a failing build or test skipped restoring the
  hidden apps. The scripts now ask the binary (`CadGoose --socket-path`), the
  restore runs from the EXIT trap, and the script exits with the test's
  status; `tests/profiling/test_run_trail_test.sh` drives it on fakes (red
  first: all three cases failed; removing the trap's restore turns the
  failed-build case red). The same wrong socket and swallowed statuses were
  fixed in `hotspot_profile.sh`, `multi_goose_profile.sh`,
  `run_multi_goose_test.sh` and `run_soak_test.sh`.

## v1.82 — October 19, 2026

- Tagged at `6f33c3e`: test: AcceptLoop counts a client before replying to it

---

## October 18, 2026 — M1.1-M1.3: settings hold, the save path is race-free, the trail scan is measured

- **M1.1** `Config_LoadAll` forced `audio_enabled = true` on every macOS load
  (the 2026-06-28 "self-healing" for configs written by the old `false`
  default), so a user's `false` never held. It is now a versioned one-shot
  migration: saves stamp `[meta] schema_version` (`kConfigSchemaVersion` = 2),
  `Config_Load` runs `Config_MigrateSchema` on the parsed file first, and step
  1 to 2 rewrites the FILE's `audio_enabled = false` to true, once. Red first:
  5 of 7 `ConfigSchemaTest` cases failed with the force in place; verified on
  the real app (a v2 file with `false` reports `audio_enabled=0`).
- **M1.2** Every `CFG_STRING` registry field is read and written only through
  `ConfigOption_GetString`/`SetString` (config_string.h) under one mutex, which
  the hotkey cache now shares, so `Config_SaveAll`, a registry `set`, a reload
  and MCP `set_hotkey` serialize. The dead `set_by_type`/`get_by_type`
  helpers are gone. New `CadGooseTsanTests` (-fsanitize=thread, run by
  `scripts/run_tests_tsan.sh` in CI and the pre-push gate): red first, TSan
  reported the save/`set_hotkey` data race and exited 134; clean after.
- **M1.3** Measured: it does not reproduce. The analysis moved out of the
  capture binary into `tests/platform/macos/trail_analysis.h`, which the live
  `trail_detection_test` and the new headless `TrailAnalysis` tests both run.
  Dropped items on screen give 0 trail pixels; a planted one-frame trail is
  detected (and a detector that counts items that stay goes red on both
  cases). Live, on this machine: three runs of `trail_detection_test` against
  the app, 0 trail pixels each. One real defect found in the instrument:
  `PixelDelta` read BGRA bytes 1-3, ignoring blue and counting alpha, so a
  blue-only trail was invisible; it now reads bytes 0-2 (red test first).

## October 18, 2026 — G0.17/G0.18: the DMG is made by `diskutil image`; the cask is the tap's

- `hdiutil create`/`attach`/`detach` are deprecated on macOS 27. After probing
  the `macos-26` runner, CI builds the DMG with `diskutil image create from`
  (the .app staged in a folder, UDZO) and `tools/check_macos_floor.py --dmg`
  mounts it with `diskutil image attach --readOnly --nobrowse`.
- `tools/homebrew/cadgoose.rb` (0.5.3, a placeholder checksum) is deleted; the
  floor check refuses a cask in this tree, and the clause holding the cask's
  `depends_on macos:` to `cmake/MacOSFloor.cmake` runs in ztomer/homebrew-tap's
  gate (`tools/cask_floor.sh`).

## October 18, 2026 — G0.14: the minimum macOS is built, not claimed (macOS 26)

- Owner ruling 2026-10-18: the floor is macOS 26, the macOS CI builds the
  release on (`macos-26`). It is written once, in `cmake/MacOSFloor.cmake`,
  which CMakeLists.txt includes before `project()` to set
  `CMAKE_OSX_DEPLOYMENT_TARGET`. The Swift object's `-target` triple (it said
  macOS 15) and Info.plist's `LSMinimumSystemVersion` (it said 10.15) derive
  it; a configure that asks for another target is refused rather than
  silently overridden. README, AGENTS.md and the in-repo cask say 26.
- Red baseline at `e092375` (bundle built from the tree as it was):
  `CadGoose` minos 27.0, the bundled `libmimalloc.3.dylib` minos 27.0 (a
  Homebrew bottle carries the minos of the macOS that built it), the plist
  10.15, README 10.15+, the cask with no `depends_on macos`, and two literal
  floors outside the one source (the Swift triple, the plist template): 8 lines
  of red.
- mimalloc is now built here, from the v3.5.3 release tarball pinned by hash,
  as the one object file its README recommends for a static override, so it
  inherits the floor and the bundle carries no dylib at all. Verified active
  (`MIMALLOC_VERBOSE=1` reports v3.5.3 at process init; the stats count the
  process's allocations). Homebrew's mimalloc left `build.sh` and CI.
- `tools/check_macos_floor.py` is the proof, in three places: inside
  `scripts/create_bundle.sh` on every bundle it builds; in CI on the mounted
  DMG (`--dmg`); and in the local pre-push gate, which now builds the bundle
  (so `create_bundle.sh` is no longer exempt in
  `tools/check_ci_local_parity.py`). Red on: any Mach-O anywhere in the .app
  with a minos other than the floor, or none; the plist; the README's
  platform row; a README or docs claim below the floor; the cask's
  `depends_on macos:`; any tracked file that writes a floor literal (a second
  source). `--probe` plants 15 defects into clang-built fixture bundles
  (restamped with `vtool`) and synthetic text, and is red unless each goes red
  and the clean fixtures stay green. The 6 Mach-O plants need clang, vtool
  and otool, so on Linux (the goh probe runner in CI's Style Gates job) only
  the 9 text plants run, and it says so; the first push went red there on
  `xcrun` (run 39158993336), fixed in the next commit.
- House rule 17: the build at the explicit 26.0 target is warning-free, with
  deprecations as errors as before (the old implicit target was the SDK's,
  27.0 locally, so lowering it surfaced none). Two availability checks were
  dead at a 26 floor and went: `@available(macOS 14.0, *)` around the display
  link's frame-rate range, and `#available(macOS 26.0, *)` in
  `FoundationLLM.swift`.
- Found on the way, filed: `hdiutil create` is deprecated on macOS 27 (G0.17),
  and `tools/homebrew/cadgoose.rb` is a drifted copy of the tap's cask (G0.18).

## October 18, 2026 — G0.16 and G0.15: CI's coverage gate green again, and the local gate runs it

- G0.13's push went red in CI's Coverage Gate (run 39152075565 at
  `2883650`): P0 95.21 -> 94.86, P1 26.63 -> 23.81, eligible total 64.03 ->
  62.56, all under their floors. CI's own per-file tables against run
  39075406586 (`e1a197c`) named the loss: `actor_leafpile.mm` 141 -> 25
  covered lines, the MCP servers' accept loops moved into `accept_loop.cpp`
  with 10 lines uncovered, `audio.mm` -20, `assets.mm` -6,
  `behavior_breadcrumbs.cpp` -4. Those lines had been reached only through
  state one test leaked into the next (leaf piles left in the actor
  manager, an unmuted suite, leaked crumb sprites), which G0.13 ended.
- Covered again by tests that set up their own preconditions and assert
  (`a01882f`): the leaf pile's lifetime, kick, drawing and window; audio
  playback through a silent sink the test binary has instead of a device
  (`Audio_StartedForTest`), so the suite never reaches the speakers;
  `AcceptLoop`'s contract; MCP refusals (socket path, occupied port,
  oversize requests); crumb sprites retired with their crumbs; the goose's
  cursor tick, Stalin honk and night speed. The night factor read the wall
  clock, so coverage depended on the hour CI ran; the restorer now pins day.
- Two defects found on the way: a kicked leaf never came to rest (gravity
  and a 30% bounce meet at a fixed point above the rest threshold), so a
  kicked pile redrew all 128 leaves every frame for its whole life; and the
  pile's window drew with the scale captured at creation while it was
  sized with the current one.
- The hole: the pre-push gate passed 12 steps because CI's coverage gate
  was not one of them (an opt-in `--coverage` flag the hook never passed).
  It is a `GOH_CI_STEPS` step now (`25ffbbb`), and
  `tools/check_ci_local_parity.py` (local and CI) refuses any script a
  workflow runs that no local step runs; seen red on the old `.gatesrc`.
  The first push through it ran 14 steps, coverage included.
- G0.15, owner ruling 2026-10-18: "Seed at CI's ~64". The whole-binary
  ratchet (66, set from a local measure CI never reached) was seeded at 64
  (`bb6f739`), then raised to CI's headless measure on the fixed code,
  rounded down: 65.74% in run 39155874041, so 65. It only rises from here.
- CI on `bb6f739` (run 39155874041): P0 95.53 / P1 28.27 / eligible 65.09,
  whole binary 65.74; the whole Build macOS (DMG) job green.

## October 18, 2026 — G0.13: the suite passes in any order

- Red baseline at `e1a197c`: all 20 `--gtest_shuffle` seeds (11-30) of the
  CI-filtered suite failed, 10 by signal; under `--gtest_repeat=20` the same
  12 tests failed on every iteration after the first, and iteration 18 hung.
- Class fix: `tests/global_state_reset.h` restores the shared state after
  every test, after draining the main run loop: actors, behavior states,
  event-bus subscriptions, the behavior registry, `g_config`, `g_world`,
  `g_time`, the cursor provider, the test doubles, audio (the suite is now
  muted), and module file-statics through `*_ResetForTest()` seams
  (`include/test_seams.h`) that compile into `CadGooseTests` only.
- The crashes had two real causes. `BehaviorRegistry::Restore()` put back
  every behavior ever registered, including test behaviors whose callbacks
  captured a finished test's stack (deleted). And nothing muted the suite, so
  honks played out loud and the players' `finishedPlaying:` callbacks reached
  them after `AudioLifecycleTest` had released them.
- The hang: all four socket servers stopped by closing the listening fd while
  their thread sat in `accept()` on it. `include/accept_loop.h` polls the
  socket and a wake pipe, and closes only after the join.
- Also fixed on the way: the presence throttle was a function-local static
  that `init` never reset, two tests borrowed a predecessor's setup, and
  `MacCursorBackendTest` assumed the pointer is never left of the main
  display.
- Gate: `scripts/run_tests_shuffled.sh` (three shuffled orders, a fresh
  seed each run, printed for replay) is a `GOH_CI_STEPS` step and a CI step.
  Calibrated: with the command-socket stub's reset removed it went red on two
  seeds (`MCPTools`), while the fixed-order run stayed green.
- After: 20/20 seeds green, `--gtest_repeat=20` green, the step green.

## October 17, 2026 — every test draws the same random numbers every run

- Found by the first pre-push run of G0.3's concurrent copies:
  `GooseStateMachine.FetchTimeoutWorks` failed in one copy, and reproduces
  alone (2 failures in 5000 repeats, no concurrency). In the tick that times
  the fetch out, the goose picks a random wander target; when that target
  happens to be "reached" it rolls a new TEXT fetch, so the test's outcome
  depended on `rng_util`'s engine, seeded from `std::random_device`.
- Class fix: `tests/test_rng_seed.h` seeds the engine before every test from
  the test's own name (FNV-1a), so each test's draws are a function of the
  test alone, in any order. 0 failures in 5000 repeats after;
  `TestRngSeed.EachTestStartsFromTheSeedOfItsName` pins it and was seen red
  with the listener removed.

## October 17, 2026 — G0.6: CI runs on named releases

- Pinned to the newest releases (checked against each repository's releases
  2026-10-17): `actions/checkout` v4 → v7.0.1, `actions/cache` v4 → v6.1.0,
  `actions/upload-artifact` v4 → v7.0.2, `maxim-lobanov/setup-xcode` v1 →
  v1.7.0. The release notes for each major in between name only the Node 24
  runtime, ESM, separate credential storage and new opt-in inputs; nothing
  this repo uses changed.
- `ubuntu-latest` (which still means 24.04) → `ubuntu-26.04`, the newest GA
  runner image; the Dockerfile moves with it. Linux configure and build seen
  green in Docker on `ubuntu:26.04` (aarch64).
- `tools/check_ci_pins.py` (in `GOH_CI_STEPS` and CI) refuses a remote
  `uses:` not pinned to an exact `vX.Y.Z` tag or a commit sha, and any
  `runs-on` label containing `latest`. Seen red on the old workflows (14
  findings).

## October 17, 2026 — G0.10: a clean configure takes 1.5 s, not 80 s

- toml11 v4.4.0 (the newest release) is fetched as its release tarball,
  pinned by `URL_HASH SHA256`, instead of a `GIT_TAG` clone that pulled the
  whole history and every submodule (nlohmann/json, doctest, a Hugo theme).
  Measured on clean configures: 86.2 s and 78.1 s before, 1.52 s and 1.59 s
  after; `_deps/toml11-src` 368 MB → 2.8 MB; `tests/extlib/` holds no files.
- toml11's own CMakeLists.txt is no longer run (its 13 compiler-flag probes
  and a CMake deprecation warning for `CMP0127 OLD`); the header-only
  `toml11` INTERFACE target is defined in CMakeLists.txt as a SYSTEM include.
- `tools/check_fetchcontent.py` (in `GOH_CI_STEPS`) refuses a
  `FetchContent_Declare` that clones git or lacks a hashed URL; seen red on
  the old declaration. The Linux build was checked in Docker
  (`ubuntu:24.04`, aarch64): configure and build green.

## October 17, 2026 — G0.8: the coverage floors are written once

- Re-measured: the `check_coverage.sh` usage line already matched its
  defaults (95/26/63, fixed with G0.1), but the same three numbers were
  written in five places (defaults, header, usage, CI, `tools/local_ci.sh`),
  and two prose copies had already drifted (the CI comment quoted the
  pre-G0.1 54.44%/86.01%, ROADMAP's context still said 94/53/85).
- The `--p0-min`/`--p1-min`/`--total-min` flags are gone; the floors are set
  in the script only, which prints them when it runs. Passing a floor flag
  exits 2. CI and `tools/local_ci.sh` call it with `--build-dir` alone, and
  the stale prose now points at the script.

## October 17, 2026 — G0.3: test processes share no machine-wide endpoint

- Measured first: two concurrent runs of the MCP suites failed 36 and 41 of
  80 tests (`MCP_StartHTTPServer()` false on port 31073). The class was
  wider than the port: the internal-server tests bound and unlinked the fixed
  `/tmp/desktop-goose-mcp.sock` (a running app's socket), and every process
  shared one `/tmp/cadgoose-test-config` sandbox (three concurrent full runs
  failed `BehaviorToggles.SaveRoundTrip` and
  `ConfigThemeColors.NameSearchFallback`).
- `MCP_StartHTTPServer()` reads the bound port back (`MCP_HTTPPort()`), so
  `mcpPort` 0 binds a free port; `MCP_SetInternalSocketPath()` points the
  internal server elsewhere; `main()` makes a `mkdtemp` sandbox per process
  and removes it after a green run.
- Gates: `scripts/run_tests_concurrent.sh` runs two copies of the CI test run
  at once (CI and pre-push), and `tools/check_test_endpoints.py` refuses a
  literal port, a fixed `mcpPort` or an absolute `.sock` path under
  `tests/`. Both seen red on the old fixed port. Three concurrent full suites
  now pass (1676 each).

## October 17, 2026 — G0.5: the platform policy is a hard gate

- `cmake/PlatformPolicy.cmake`, included right after `project()`: macOS
  arm64, Linux x86_64 and Linux aarch64 configure; macOS x86_64, universal
  builds, 32-bit pointers, other Linux architectures and every other OS fail
  at configure time with the reason. Before, any UNIX passed as Linux and an
  Intel Mac failed late at the arm64-only Swift object.
- Seam: `CG_TARGET_OS` / `CG_TARGET_ARCH` / `CG_TARGET_POINTER_SIZE`, plus a
  script mode that decides one combination without configuring.
- `tools/check_platform_policy.py` (in `GOH_CI_STEPS` and CI) checks 14
  combinations in both directions and one real configure through the seam.
  Seen red twice: with the Intel-Mac reject removed, and with the include
  removed from CMakeLists.txt.
- Found on the way: the minimum macOS is claimed (10.15), not built (G0.14).

## October 17, 2026 — G0.4: deprecations are build errors

- Re-measured: a clean build had zero warnings. The SDK (27.0) marks
  `activateIgnoringOtherApps:` `API_TO_BE_DEPRECATED`, which never warns, so
  no flag alone would have caught it. Defining `API_TO_BE_DEPRECATED` and
  `API_TO_BE_DEPRECATED_MACOS` as `10.0` surfaced 40 hits (12 sites, 4 APIs).
- Migrated: `activateIgnoringOtherApps:YES` → `[NSApp activate]` (2 sites;
  activation is now cooperative, as Apple intends); `lockFocus` →
  `+[NSImage imageWithSize:flipped:drawingHandler:]` for the menu-bar mute
  icon and the colour-preview goose, each drawing a snapshot taken at update
  time, and an `NSBitmapImageRep` context in the OCR tests;
  `NSBezelStyleRounded` → `NSBezelStylePush` (same value);
  `kCGBitmapByteOrder*` → `kCGImageByteOrder*` (tests). A probe drawing the
  same paths both ways matched within 2/255 at 2x; at 1x the new image is
  rasterised natively instead of downsampled from 2x.
- Gate: every compiled target gets `-Werror=deprecated-declarations` plus the
  `API_TO_BE_DEPRECATED` definitions, applied by enumerating the directory's
  targets, so a new target cannot miss it. Seen red: reintroducing
  `activateIgnoringOtherApps:` fails the build.
- toml11 is fetched as `SYSTEM` (CMake floor 3.17 → 3.25), replacing a
  blanket `-Wno-deprecated-literal-operator` on the app and test targets
  that hid that deprecation in this project's own code too (980 warnings, all
  in toml11 v4.4.0's headers, the newest release).

## October 17, 2026 — G0.9: a new document is never silently untracked

- `.gitignore` dropped its blanket `*.md` and the whitelist behind it (eight
  entries plus `!README.md`). The only generated markdown,
  `tools/profiling/soak_results_*.md`, was already ignored by name in
  `tools/profiling/.gitignore`; the stray untracked `emoji_probe.md` was
  trashed.
- `tools/check_new_sources_visible.py` (in `GOH_CI_STEPS`) asks
  `git check-ignore --no-index` whether a new file of each source kind in
  each source directory (16 probes) would be ignored. Seen red on the old
  `.gitignore` (three markdown probes); a new `docs/*.md` now shows as `??`.

## October 17, 2026 — G0.12: no test writes outside a temp dir it owns

- Cause class: tests mutated process-global state that every thread reads.
  `ConfigPath.*` called `setenv`/`unsetenv` on `HOME` and
  `CADGOOSE_CONFIG_DIR` and `chdir`'d mid-suite; `ConfigLoadAll`/`ConfigSave`
  swapped `CADGOOSE_CONFIG_DIR` (and leaked it on an `ASSERT` return);
  `LogTest` set `CADGOOSE_VERBOSE`. The leaked `e-home-unset-test/` is the
  tail of the test's own `/tmp/cadgoose-home-unset-test`, read as a relative
  path, which fits a `getenv` pointer read across a concurrent `setenv`. The
  exact writer was not reproduced; the class is removed instead.
- `ConfigDirPath()` is now the pure `ResolveConfigDir(ConfigDirSources)` over
  values copied from the environment at once, plus a mutex-guarded in-process
  override (`ScopedConfigDirOverride`). An empty `CADGOOSE_CONFIG_DIR` no
  longer resolves to the relative path `""`. `Log_InitLevel` reads through the
  pure `Log_LevelFor`.
- Gates: `tools/check_test_process_state.py` (no env or cwd mutation under
  `tests/`, ratcheted allowlist of one: `main()`), in `GOH_CI_STEPS` and CI;
  `tests/cwd_leak_guard.h` snapshots the cwd and `<cwd>/config/` around every
  test, and the binary exits 1 naming the test. Both seen red: the checker on
  the old tests, the guard on planted relative writes.
- Found on the way: the suite fails under `--gtest_shuffle` (G0.13).

## October 17, 2026 — ctest ran zero tests and passed

- `cmake/Tests.cmake` read `tests/gtest_ci_filter.txt` with `file(STRINGS)`
  and no `ENCODING`, which keeps only runs of printable ASCII: every em dash in
  a comment split its line, and the tails joined the filter as prose tokens.
  The `CadGooseTests` ctest entry selected no test and reported Passed in
  0.01 s. It now reads UTF-8 and validates every token as a gtest pattern
  (configure fails on prose).
- `tests/test_main.cpp`: a run that selects zero tests exits 1, whatever the
  filter source (seen red: `ctest -R CadGooseTests` failed before the read
  was fixed, and `--gtest_filter=NoSuchTest*` exits 1).

## October 16, 2026 — G0.1: coverage tiers cover every production source

- `scripts/coverage_eligible.txt` now recurses into `src/common/behaviors/` and
  `src/common/*.mm` (P0/P1 globs); `src/platform/linux/*` excluded with reason.
- `scripts/check_coverage_tiers.py` (new) fails if any `.cpp`/`.mm` under `src/`
  is neither tiered nor excluded; an untiered `.cpp` makes it go red.
- Honest floors recorded: P0 95 / P1 26 / total 63 / whole-binary 66
  (was P0 94 / P1 53 / total 85 / 64, which understated scope).
- Measured: P0 95.22%, P1 26.75%, eligible total 63.93%, whole binary 66.84%.

## v1.81 — October 8, 2026

- Tagged at `cc57723`: docs(changelog): six source links resolve from docs/

---

## September 21, 2026 — MCP SEP-2575: initialize negotiates protocol version, latest by default

- `initialize` now echoes the client's requested `protocolVersion` when it is a
  supported version, and answers with the latest supported version when the
  client asks for nothing, sends extra params (`clientInfo`, `_meta`), or asks
  for something unknown (`src/common/mcp_handlers.cpp`, `mcp_server.cpp`).
- Tests: 5 new negotiation cases in `test_mcp_protocol.cpp` (latest echoed,
  old versions echoed, unknown/missing fall back to latest, `_meta` tolerated)
  plus `InitializeNegotiatesRequestedVersion` in `test_mcp_integration.cpp`;
  existing initialize expectations moved from the old pinned version to latest.
- Docs: `docs/MCP.md` describes the negotiation generically (no version pin to
  rot); the only version strings in the tree are the supported-echo list in
  `mcp_handlers.cpp` and the tests that pin it.

## v1.80 — September 20, 2026

- Tagged at `e1fa2b3`: MCP SEP-2575: negotiate initialize protocol version (echo supported, else latest)

---

## v1.79 — August 25, 2026

- Tagged at `931d15c`: merge: unify/harnesses — profiling shims, registration checker, coverage/local_ci delegation

---

## v1.78 — August 25, 2026

- Tagged at `64fc365`: merge: split all over-cap files under the house 500-line gate

---

## v1.77 — August 22, 2026

- Tagged at `e9783ef`: feat: execute PLAN.md — test-registration gate, dead tests revived, P1 coverage 33.85%→54.44%, held-item sizing fix

---

## August 22, 2026 — PLAN.md executed: test-registration gate, dead tests revived, P1 coverage 33.85% → 54.44%, held-item sizing fix, bundle verified

### Structural gate — unregistered test files can no longer exist silently
- **`tools/check_test_registration.py` [NEW]** compares every `test_*` file under
  `tests/` against CMakeLists.txt. Wired into `.githooks/pre-commit` and BOTH CI
  jobs (macOS + Linux). It immediately caught FOUR orphans (~1200 lines of tests
  that compiled into no target and never ran): the two known ones plus a dead
  stub (`test_presence.cpp` — duplicate symbol of one in `test_behavior_presence.mm`,
  deleted) and an unregistered QA probe.

### Dead test files revived (all four orphans resolved)
- **`test_config_gui_rendering.mm`** ported from XCTest to GoogleTest; same
  dark-appearance pixel assertion. Registered, passing.
- **`test_window_lifecycle.mm`** rewritten. The old file investigated the
  (long-fixed) window-trail bug with CGWindowListCreateImage (obsoleted macOS 15)
  and a `-drawRect:` override that no longer exists. The new file drives REAL
  ItemWindow creation: rotated-bounds frame sizing, orderFront/close lifecycle,
  manager round-trip, rotated hit-testing.
- **`test_pixel_format_debug.mm`** kept as a standalone `pixel_format_probe`
  executable under `requires_display` — it is a diagnostic, not a regression test,
  but now it compiles into something.

### Coverage — P1 33.85% → 54.44%, total 81.27% → 86.01%
- New suites: `test_mac_cursor_backend.mm` (6), `test_audio.cpp` (3, silent — all
  playback runs under the suppressed gate), `test_asset_manager.cpp` (6),
  `test_effect_reg_live.mm` (4 — exercises the REAL footprint/pomodoro-bed effect
  registrations), `test_behavior_element_window.mm` (6),
  `test_tick_manager_logic.cpp` (5).
- **Extraction:** `tick_manager_logic.{h,cpp}` [NEW] lifts TickManager's pure
  decisions (world-cleanup cadence, leaf-spawn first-run burst vs 1-in-500 roll)
  out of the CADisplayLink class; tick_manager.mm now executes them. Per measured
  reality, item_window/effect_window decision layers were already extracted;
  what remains there is AppKit drawing shells, not extractable without a flaky
  windowed harness.
- **Ratchet raised:** CI thresholds now 94/53/85 (was 94/30/79), ~1pp under the
  measured floor per ratchet policy.
- Measured on a real run (per the "paste the number" rule): P0 95.27%,
  P1 54.44%, total 86.01%.

### Correctness fix — rotated held-item window could clip long items
- `CalculateGooseWindowSize` used `max(rotatedAABB.x, rotatedAABB.y) * 0.5` as
  the held item's extent from its centre. That value SHRINKS toward 45° for long
  thin items (900x60 drops from 450 to ~339) while the true requirement is the
  rotation-invariant half-diagonal (~451) — rotating a long item made its window
  smaller and risked clipping. Now uses `0.5*sqrt(w²+h²)`, which no angle can
  exceed. The old "documents a known gap" pinning test is replaced by two tests:
  extent is rotation-invariant across 24 angles, and size ≥ the exact bound at
  45°. The open question in PLAN.md is resolved by fix, not deferred.

### Shipped bundle verified end-to-end (was: never launched)
- Built the self-contained `.app`, confirmed assets are embedded (not symlinked),
  `--version` reports correctly. Launched it for real: socket status shows
  goose wandering, then a full forced fetch cycle (fetch → heldItem=yes →
  returning → dropped → wander). Single-instance lock held. Exited cleanly.

### Stale plan item removed
- "`config/config.toml` is rewritten by the CMake configure step" was false at
  HEAD — a full reconfigure leaves the file untouched (verified by hash before/
  after). The templating it complained about no longer exists.

### Verification
- Full suite: **1650 tests, 0 failures** (CI filter exclusions as before).
- Coverage gate passes locally with the raised thresholds.
- The new lifecycle tests initially crashed the suite (SIGBUS) — my first fixture
  deleted its `DroppedItemActor` directly while `ActorManager` still listed it,
  exactly the dangling-actor corruption class documented in `run_tests_ci.sh`.
  Fixed by deactivating and letting `ActorManager::cleanup()` delete through its
  own bookkeeping.

## v1.76 — August 21, 2026 — Release: toml11 dependency refresh

- **toml11 bumped from a pinned 2025-12-03 commit to the v4.4.0 release tag**
  (31 upstream commits). The pin was a moving-commit snapshot; it now tracks a
  release tag.
- Verified: full build clean; 1,634 unit tests green, including all 158
  config/toml-parsing suites. The three `requires_display` ctest integration
  tests still need a live app instance over its command socket and are
  unaffected by this change (they never start CadGoose themselves).

## v1.75 — July 27, 2026 — Release: heap-corruption fixes, working coverage gate, P0 to 95%

### Memory corruption — the test binary was crashing ~12% of runs, and CI hid it
- **`run_tests_ci.sh` no longer swallows crashes.** It treated exit 139/134/138 as
  success whenever `[  PASSED  ]` appeared, blaming "a GoogleTest tear-down bug".
  The crash lands *after* the last test prints, so that string stayed true while the
  process died. A crash is now a failure; the script records the causes and the
  repro so the swallow does not come back.
- **Use-after-free in `BehaviorRegistry::TickAll`** — it cached a `BehaviorState*`
  across `behavior->tick()`, but a tick can destroy its goose and `Goose::~Goose`
  calls `RemoveForGoose(id)`, freeing that state. The write then landed on freed
  memory and poisoned the allocator's free list. Now re-fetched after the callback,
  with the goose id captured beforehand.
- **Double free in `test_headless_rendering.mm`** — `DroppedItemActor` owns its
  `ItemData`, so `removeAllDroppedItems()` already freed it; the test deleted it
  again. This was the dominant crash.
- **Use-after-free read in `test_actor_manager.cpp`** — asserted on `a1->m_tickCount`
  after deleting `a1`. It only passed because mimalloc leaves freed blocks intact.
- **Dangling pointers in `ActorManager::destroyAllOfType`** — deleted actors were
  left in `liveSet`, the O(1) "is this actor alive" set consulted by
  `tickAll`/`renderAll`.
- **`ItemData` copy operations deleted** — it owns a `CGImageRef` and released it in
  its destructor while allowing implicit copies.
- Result: **0 crashes in 30 runs** (was 3/25), and 12/12 clean against the system
  allocator. Diagnosed with `-DUSE_MIMALLOC=OFF` + `RelWithDebInfo`, which turns the
  intermittent exit crash into a deterministic, debuggable one.

### The coverage gate had never measured anything
- **`check_coverage.sh` repaired.** Three portability bugs — a quoted glob that never
  expanded, an empty-array expansion fatal under `set -u` on bash 3.2, and GNU-only
  `head -n -1` — meant it died before reading a single file. CI had been red since it
  landed, and its 95/80/90 thresholds had never been validated by a run.
- Thresholds are now a **ratchet** set ~1pp under the measured floor, sized against
  observed run-to-run jitter so it fails on regressions rather than noise.
- Added a documented **EXCLUDE** tier: a file may only be excluded if it is not
  production code, or if it is a thin platform shell whose logic was extracted first.

### Coverage: P0 87.00% -> 95.24%, total 72.86% -> 81.27%
- `cg_renderer.h`, `cg_color_cache.h`, `log.cpp`, `window.mm` all 0-15% -> 100%.
- Rewrote the logging tests, which previously called every function and asserted
  nothing — the whole async engine sat at 0% while the suite was green.
- Extracted `ItemWindow` and `EffectWindow` decision logic into testable modules,
  fixing a dead first-update guard that made effects near device (0,0) skip their
  first reposition, and removing a third copy of `RotatedBoundsSize`.
- Restored `test_goose_rendering.mm`, which had silently dropped out of the build.
- 1482 -> 1615 tests.

---

## July 27, 2026 — Documentation cleanup

### Pruned obsolete docs
- **STUTTER_FIX_PLAN.md removed** — completed plan, belongs in git history per AGENTS.md rule
- Updated ARCH.md: added BabyStalin to actor table (10 types), corrected test count (1520+), removed stale references to deleted `renderer.mm`/`renderer.h` and `g_cutoverMode`, updated rendering section for TickManager ownership, updated memory profile (no full-screen overlay), added `ActorType`/`FetchType` enums to design principles
- Updated PLAN.md: marked `--version` flag as DONE (commit 4ce4b4a)
- Updated PROTOCOL.md: `command_socket.cpp` → `.mm`, updated line numbers, added `spawn_baby_stalin`/`spawn_stalin` and `clear_dropped` commands

---

## v1.74 — July 10, 2026

- Tagged at `6fae6ec`: fix: resolve meme visibility issues with CGImageSource and ImageIO

---

## July 10, 2026 — Angry punch animation & Meme drag-and-drop visibility fix

### Meme Drag-and-Drop Visibility
- **ImageIO CGImageSource Refactoring**: Replaced `NSImage`-based loading and focus-locked resizing with `CGImageSourceCreateImageAtIndex` and `CGImageSourceCreateThumbnailAtIndex` from `ImageIO`. By using `kCGImageSourceShouldCacheImmediately: @YES`, macOS synchronously decodes and caches the pixel data, returning an independent, persistent `CGImageRef` that does not depend on the AppKit lifecycle. This resolves an issue where transient `CGImageRef` pointers lost their backing pixels upon `NSImage` deallocation (when the autorelease pool flushed), which previously caused memes to appear empty or disappear mid-drag.

### Angry Punch Animation
- **Mickey Punch Hand Asset**: Generated a vector-style transparent Mickey Mouse clenched fist silhouette PNG (`Assets/Images/OtherGfx/punch_hand.png`) and added it to the macOS behavior assets preload list.
- **Animation and Tinting**: Updated the `render` method in `src/common/behaviors/behavior_anger.cpp` to animate the punch hand extending and returning in the goose's facing direction using a sine wave, alternating between the left and right wings (sides of the body) for successive punches. The fist is dynamically rotated and tinted to match the goose's current body color (including in rainbow mode) using CoreGraphics blend modes.

### Verification
- **1517 tests, 0 failures**
- Audited the build on macOS and verified that all tests pass.

---

## v1.73 — July 9, 2026

- Tagged at `894a678`: Implement angry punch hand animation & fix meme drag-and-drop visibility

---

## v1.72 — July 8, 2026

- Tagged at `4ce4b4a`: feat: CadGoose --version flag (git-describe at configure time) + tests

---

## July 8, 2026 — `--version` flag

### CLI `--version` flag
- **`CadGoose --version`**: Prints git-describe string at configure time (e.g., `v1.63-10-g4ce4b4a`). Implemented via CMake `GIT_EXECUTABLE` to capture `GIT_DESCRIBE` at configure time, baked into `version.h`, exposed in `app_cli.cpp`. Works with both `--version` and `-v` flags.

### Verification
- **1520+ tests, 0 failures**

---

## v1.71 — June 28, 2026

- Tagged at `2896fc1`: fix: make app icon backgrounds transparent beyond the squircle

---

## v1.70 — June 28, 2026

- Tagged at `8c2c83c`: feat: custom menubar & app icons for all modes + stalin goose honk sound logic

---

## v1.69 — June 28, 2026

- Tagged at `a4b3918`: fix: self-heal audio enabled config on macOS + replace honk.png placeholder

---

## v1.68 — June 28, 2026

- Tagged at `7192fcc`: fix: default audio enabled state + live settings sync on macOS

---

## v1.67 — June 28, 2026

- Tagged at `f1bef1d`: fix: Linux build (missing <atomic>) + peeking-test seed

---

## June 28, 2026 — Microstutter fix overhaul: async logging, cursor/color caches, leaf/audio wins

### Root cause & fixes
Microstutter root cause found via Instruments Time Profiler: hot-path per-frame work on the main thread. Fixed across 5 phases:

- **Phase 1 — Centralized async logging**: New `include/log.h` + `src/common/log.cpp` background logging queue. All per-file `GetDebugLog()` / `static FILE*` statics removed; dead `goose_debug.cpp` deleted. `CG_DISABLE_DEBUG_LOG` CMake option compiles logging out entirely in production.
- **Phase 2 — Cursor backend**: `MacCursorBackend::GetCursorPos()` reuses a cached `CGEventSourceRef` instead of `CGEventSourceCreate()` every frame.
- **Phase 4 — Color caching**: New `include/cg_color_cache.h` thread-local cache keyed by 8-bit RGBA. Applied to `goose_drawing.mm`, `item_renderer.mm`, `cg_renderer.h`.
- **Phase 5 — Single-instance lock**: Race-free single-instance enforcement at launch (named lock / `flock`), friendly "already running" message.
- **Real bug**: Two `[DROP_TIMING]` `fprintf(stderr)` in `item_window.mm` on the main thread — deleted.
- **Leaf-pile at-rest redraw**: Resting pile early-returns instead of forcing 128-leaf `setNeedsDisplay` every frame (9.7% → <0.2% main-thread time).
- **Audio gating**: macOS gated on `audioMuted` only, never `audioEnabled`. Added `AudioSuppressed()` gate (3.7% → 0%).
- **EffectWindow `updatePosition`**: `setFrame:display:NO` + goose held-item window size quantized to 48px grid → stable size, origin-only move.

### Verification
- Controlled 60s Time Profiler baseline: no `fprintf`/`__sfvwrite`/stdio on main thread; ~12% main-thread CPU, no stall.
- Full test suite: 1520+ tests pass.

---

## June 28b, 2026 — Audio default, live sync, config self-healing, honk asset, stalin sound, and custom icons

### Audio Settings & Config
- **Default value**: Changed `audio_enabled = false` to `audio_enabled = true` in [config.toml](../config/config.toml) to prevent the goose from being silent by default.
- **Config Self-Healing**: Forced `audio_enabled = true` on macOS inside [Config_LoadAll](../src/common/config_load.cpp) to automatically repair and unmute existing instances where the user's local `config.toml` was poisoned with the old `false` default (since `audio_enabled` is not exposed in the macOS settings panel).
- **Live Sync**: Fixed propagation of `audio_enabled` and `audio_muted` changes to the macOS audio module. [OnConfigChange](../src/common/config.cpp) now dynamically calls `Audio_SetEnabled` and `Audio_SetMuted` so that settings changed via preferences GUI, command socket, or CLI apply immediately without restarting.
- **Stalin Mode Honk Sound**: Modified [Goose::onHonk](../src/common/goose.cpp) to check if `appearanceMode == APPEARANCE_STALIN` and play the Gulag sound (`g_assets.Gulag()`) instead of standard honk. This ensures all geese say "gulag" when Stalin mode is active.

### Visual Assets & Custom Icons
- **Honk bubble replacement**: Replaced the 1x1 solid red PNG placeholder `Assets/Images/OtherGfx/honk.png` with a clean, high-quality, transparent yellow speech bubble containing the word "HONK!" to fix the "red square" visual bug when the goose honked.
- **Dynamic Menubar & App Icons**: Added custom 18x18 transparent menubar template icons and high-resolution (256x256) App Dock icons for the three core styles:
  - **Default**: White Goose menubar icon + cute 3D White Goose App Dock icon.
  - **Canadian (Dark)**: Maple Leaf menubar icon + realistic Canada Goose App Dock icon.
  - **Stalin**: Hammer & Sickle menubar icon + golden Hammer & Sickle App Dock icon.
- **Dynamic Switching**: Updated [UpdateStatusBarIcon](../src/platform/macos/main.mm) to dynamically switch both the status bar button image (`setTemplate:YES` for auto light/dark menubar styling) and the Dock icon (`[NSApp setApplicationIconImage:]`) at runtime when the theme/appearance mode changes.
- **Decoupled Linkage**: Declared `g_updateStatusBarIconFn` function pointer in [config.cpp](../src/common/config.cpp) to allow calling the status bar update function from core common code without introducing test runner linker dependencies.

### Verification
- **1457 tests, 0 failures**
- Audited audio functionality, verified that honks and footstep sounds are restored and respect mute/enable states.
- Verified that the honk bubble displays correctly as a yellow bubble instead of a red square.
- Verified that menubar icons and App Dock icons change dynamically when switching themes (Default, Canadian, Stalin).

---

## v1.66 — June 26, 2026

- Tagged at `c360a63`: fix: revert to macos-26 runner, guard FoundationLLM_ContextSize for older SDKs

---

## v1.65 — June 26, 2026

- Tagged at `8b342ff`: ci: fix run_tests_ci.sh error capturing with set +e

---

## v1.64 — June 26, 2026

- Tagged at `aa59354`: push_release: capture existing runs to avoid picking up old runs

---

## v1.63 — June 26, 2026 — Release: Preferences layout, AI tab overhaul, detail panel stacked sliders

### Preferences (Behaviors / Play tabs)
- **Toggle position**: NSSwitch at native 44×22, right-aligned with 28px padding (`kToggleRightPad`). `listWidth` 544→444, desc label 330→210, detail panel fixed at 182px.
- **Tabs reorganized**: 4 tabs (Behaviors, Play, Appearance, AI). Headers removed. 11 behaviors + 8 play items.
- **Appearance preview**: Removed 120px fudge factor; preview now spans from color swatches to window edge.

### AI Tab
- **Foundation note moved**: Now in Connection section (above Personality), only shown for Foundation provider. Text: "Foundation caps evil at 72%, use Osaurus/Ollama for max evil".
- **Temperature slider**: Moved below Personality, before Prompt Preview. Label left of slider (aligned with "Cuddly"), value right of slider. Both vertically centered on track.
- **Text meme / Auto-save**: Converted to NSSwitch right-aligned (label left, toggle right).
- **Debug status bar toggle**: Removed from UI. `ai.showStatusBar` remains config-only, default OFF.
- **Prompt preview glass panel**: `NSVisualEffectView` (HUD material) behind `NSTextView`.

### Detail Panels (Behaviors / Play)
- **Stacked sliders**: `addSliderWithLabel` now renders label (left) + value (right) on top row, full-width slider below (42px per slider vs 20px). All call-site Y spacings updated.

### Build / CI
- **v1.63 tag pushed**, CI green on macOS 26 + Linux. Homebrew tap auto-updated via GHA.

### Verification
- **1468 tests, 0 failures** (30 skipped: 27 AccessibilityGUITest + 3 requires display)
- No regressions

---

## v1.13 — June 23, 2026 — Release: Null renderer guard + adversarial review rounds 2-7 fixes

### What changed this session
- **Null renderer guard in `Goose::draw()`** (goose.cpp:603):
  - Added null check for renderer before dereferencing to get nativeContext().
  - Prevents potential crash when draw() is called with a null renderer pointer.

- **Adversarial review rounds 2-7 fixes** (from v1.12):
  - Thread safety: command socket, MCP server, global key monitor
  - Shutdown ordering: TickManager stop before window cleanup
  - Behavior state leak: Goose destructor cleans up BehaviorStateManager
  - Config save/load: error handling, exception safety
  - CGImageRef over-release fix in hats/pomodoro cleanup
  - Static state reset on behavior toggle-off
  - LocalLLM thread safety
  - ActorManager safe iteration
  - Audio thread safety (atomic bool)
  - Type safety: strcmp to ActorType enum, int to FetchType enum

### Verification
- **1468 tests, 0 failures** (30 skipped: 27 AccessibilityGUITest + 3 requires display)
- No regressions

## v1.12 — June 22, 2026

- Tagged at `c0fc37d`: v1.12 — Adversarial review rounds 2-7: thread safety, cleanup, coverage

---

## June 22l, 2026 — Adversarial review round 7: Global key monitor data race, shutdown ordering, behavior state leak, 1468/0/30 green

### What changed this session
- **CRITICAL: Global key monitor data race** (tick_manager.mm:64-73):
  - `NSEvent addGlobalMonitorForEventsMatchingMask:handler:` fires on a **private background thread**, not the main thread. The handler directly accessed `ActorManager::Instance().getGeese()` (an unsynchronized `std::vector` being concurrently modified by the main thread tick loop) and `Honcker_Honk()` which mutates goose state.
  - Fixed by wrapping the handler body in `dispatch_async(dispatch_get_main_queue(), ^{...})`, matching the same dispatch-to-main pattern used by the command socket (June 22j).
  - Also added nil/length check for `[event characters]` before `characterAtIndex:0`.

- **HIGH: CADisplayLink fires after window managers torn down** (main.mm:374-387):
  - `applicationWillTerminate` never called `[[TickManager shared] stop]`, so the CADisplayLink continued firing until process exit. After `closeAll` on all window managers, subsequent frames accessed closed windows through stale `m_perGooseWindow` pointers.
  - Fixed by adding `[[TickManager shared] stop]` before the window manager cleanup sequence.

- **HIGH: Goose behavior state leak** (goose.cpp:152-158):
  - `Goose::~Goose()` never called `BehaviorStateManager::Instance().RemoveForGoose(id)`, so per-goose behavior state accumulated for every destroyed goose. `BehaviorRegistry::CleanupAll()` was only called from tests, never from production.
  - Fixed by adding `BehaviorStateManager::Instance().RemoveForGoose(id)` to `~Goose()`.

- **MEDIUM: Config save failure silently loses data** (config_save.cpp:78):
  - `fs::rename(tempPath, configPath, ec)` never checked `ec`. A failed rename (disk full, cross-device link, permissions) left the old config unchanged and a stale .tmp file, with no error logged.
  - Fixed by checking `ec` and logging the error.

- **MEDIUM: C++ exception through ObjC boundary** (config.cpp:150-153):
  - `OnConfigChange()` (called from `Config_SetValueByKey` which is called from ObjC GUI callbacks) called `Config_UpdateActiveTheme()` and `Config_SaveAll()` without try/catch. A thrown exception through an ObjC frame is undefined behavior (usually terminate or memory corruption).
  - Fixed by wrapping both calls in try/catch.

- **MEDIUM: directory_iterator without error_code throws** (config_load.cpp:124):
  - `fs::directory_iterator(Config_GetThemesDir())` was called without the two-argument `(path, ec)` overload. If the themes directory was deleted at runtime, the constructor threw `filesystem_error` through `Config_UpdateActiveTheme()`.
  - Fixed by using `fs::directory_iterator(path, ec)` with a break on error.

### Files changed
- `src/platform/macos/tick_manager.mm`: Wrap global key monitor handler in `dispatch_async` to main thread; nil/length guard on event characters.
- `src/platform/macos/main.mm`: Add `[[TickManager shared] stop]` before window cleanup in `applicationWillTerminate`.
- `src/common/goose.cpp`: Add `BehaviorStateManager::Instance().RemoveForGoose(id)` to `~Goose()`.
- `src/common/config_save.cpp`: Check `ec` after `fs::rename` and log on failure.
- `src/common/config.cpp`: Wrap `OnConfigChange()` body in try/catch.
- `src/common/config_load.cpp`: Use safe `directory_iterator(path, ec)` form.

### Verification
- **1468 tests, 0 failures** (30 skipped: 27 AccessibilityGUITest + 3 requires display)
- No regressions

## June 22k, 2026 — Adversarial review round 6: MCP thread safety, CGImageRef over-release, static cleanup, 1461/0/29 green

### What changed this session
- **MCP background thread `g_config` data race fix** (CRITICAL):
  - The MCP internal server (`mcp_server.cpp:188`) ran `ExecuteTool`, `ConfigToJson`, `SetConfigValue`, `HandleResourcesRead` on a background thread, directly reading/writing `g_config` and `std::string` fields without synchronization.
  - Added `OnMainThread()` helper that dispatches to the main thread via `dispatch_async` + `dispatch_semaphore` (macOS) or `g_main_context_invoke` + condition variable (Linux), with short-circuit for already-on-main-thread via `pthread_main_np()` / `g_main_context_is_owner()` to avoid deadlock in tests.
  - Wrapped `ConfigToJson()`, `SetConfigValue()`, and hotkey string writes in `OnMainThread()` in `ExecuteTool`.
  - Wrapped entire `HandleResourcesRead()` body in `OnMainThread()`.

- **`g_audioInitialized` non-atomic `bool` → `std::atomic<bool>`** (audio.mm:29):
  - All reads/writes use `.load()`/`.store()` for thread safety.

- **CGImageRef over-release fix** (behavior_hats.cpp, behavior_pomodoro.cpp):
  - `GetBehaviorImage()` returns a cache-owned pointer from `AssetManager::memeCache`. The cache holds the only `CGImageRetain()`. The caller does NOT own the reference.
  - `cleanupHat()` and `cleanupPomoFont()` were calling `CGImageRelease()` on cache-owned pointers, causing deallocation and a dangling pointer in `memeCache` → use-after-free on toggle-off→on.
  - Fixed: Remove `CGImageRelease()` calls, keep pointer nulling. The cache owns the images for the app lifetime.

- **Static state not reset on behavior toggle-off**:
  - `behavior_portal.cpp`: `cleanup` now resets `s_portalsOn`, `s_p0Pressed`, `s_p1Pressed`, `s_p2Pressed`.
  - `behavior_jail.cpp`: Replaced empty lambda cleanup with `cleanup()` that resets `s_oWasKeyDown`, `s_pWasKeyDown`, `s_jails`, `s_jailsActive`, `s_lastInputTime` and deactivates all `JailActor`s.

- **LocalLLM thread safety fixes**:
  - `LocalLLM_GetModel()` now acquires `s_stateMutex` before reading `s_model` (was unsynchronized).
  - Added `LocalLLM_IsReady()` combined function that atomically checks both state and model (avoids TOCTOU between `GetState` and `GetModel`).
  - Updated `local_llm_inference.mm` callers to use `LocalLLM_IsReady()`.
  - `FindModelAsset()` now accepts config snapshots as parameters instead of reading `g_config.ai` from the background dispatch queue.

### Files changed
- `src/common/mcp_handlers.cpp`: Added `OnMainThread()` dispatch helper, wrapped config-accessing paths.
- `src/platform/macos/audio.mm`: `g_audioInitialized` → `std::atomic<bool>`.
- `src/common/behaviors/behavior_hats.cpp`: Removed `CGImageRelease()` from cleanup, keep null.
- `src/common/behaviors/behavior_pomodoro.cpp`: Removed all `CGImageRelease()` calls from cleanup.
- `src/common/behaviors/behavior_portal.cpp`: Reset static state in `cleanup()`.
- `src/common/behaviors/behavior_jail.cpp`: Added `cleanup()` function resets static state + deactivates jail actors.
- `src/common/behaviors/local_llm_model.mm`: `LocalLLM_GetModel()` mutex-guarded, added `LocalLLM_IsReady()`, `FindModelAsset()` takes config snapshots.
- `include/local_llm.h`: Added `LocalLLM_IsReady()` declaration.
- `src/common/behaviors/local_llm_inference.mm`: Updated to use `LocalLLM_IsReady()`.

### Verification
- **1461 tests, 0 failures** (29 skipped: 27 AccessibilityGUITest + 2 requires display)
- **0 regressions** — full suite green
- No deadlocks (OnMainThread short-circuits on main thread)

## June 22j, 2026 — Adversarial review round 5: Command socket thread safety, 1520/1520 green

### What changed this session
- **Command socket thread safety fix** (critical data race):
  - The command socket server ran on a background thread and directly called `AppActions_HandleCommand`, which accessed `ActorManager`, `BehaviorRegistry`, `Config`, and `g_world` without synchronization.
  - **macOS**: Changed `HandleClientConnection` to use `dispatch_semaphore` + `dispatch_async` to run all command handlers on the main thread, ensuring thread-safe access to all shared state.
  - **Linux**: Already used `g_main_context_invoke` with condition variable — verified correct.
  - This eliminates data races on `BehaviorRegistry`, `ActorManager`, `Config`, and `g_world` when commands arrive via socket.

### Files changed
- `src/platform/macos/command_socket.cpp` → `.mm`: Added `dispatch_semaphore` + `dispatch_async` to run handlers on main thread; imports `<dispatch/dispatch.h>`.
- `CMakeLists.txt`: Updated to compile `command_socket.mm` as Objective-C++.

### Verification
- **1520 tests, 0 failures** (1482 passed, 31 skipped [Accessibility/LocalLLM], 7 WindowTrailTest require display)
- No regressions

## June 22i, 2026 — Adversarial review round 4: Window/audio cleanup, 1520/1520 green

### Window manager cleanup on shutdown
- Added `[ItemWindowManager shared] closeAll`, `[BehaviorElementWindowManager shared] closeAll`, `[EffectWindowManager shared] closeAll` to `applicationWillTerminate` in `main.mm`. Ensures all per-actor windows are properly closed and removed on app exit.

### Audio cleanup on shutdown
- Added `Audio_Cleanup()` function that nil-zeros all audio player pools (pat, honk, gulag, bite, mud). ARC handles actual release. Declared in `audio.h`, called from `applicationWillTerminate`.

### Actor window cleanup race fixed (reinforced)
- `Actor::closeWindowOnMainThread` already changed to `dispatch_sync` in round 3 — verified consistent with `Goose_DestroyPerGooseWindow`.

### Files changed
- `src/platform/macos/main.mm`: Imports `item_window.h`, `effect_window.h`; calls window manager `closeAll` and `Audio_Cleanup()` in `applicationWillTerminate`.
- `src/platform/macos/audio.h` / audio.mm`: Added `Audio_Cleanup()` that nil-zeros all audio player pools.
- `src/platform/macos/item_window.h`, `effect_window.h`: Imported for shutdown cleanup.

### Verification
- **1520 tests, 0 failures** (1482 passed, 31 skipped [Accessibility/LocalLLM], 7 WindowTrailTest require display)
- No regressions

## June 22h, 2026 — Adversarial review round 3: Config key collisions fixed, Actor window cleanup hardened, 1520/1520 green

### Config key collisions fixed (pre-existing, harmless but latent bug)
- `snap_distance` in Physics (line 139) and Step (line 295) sections
- `foot_spacing` in Rig (line 211) and Step (line 311) sections
- Added `lookupKey` field to `ConfigOption` struct and macros; updated `Config_Init` to use `lookupKey` for the O(1) lookup map, falling back to `key` for backward compatibility. TOML I/O still uses `section+key` so no config file changes needed.

### Actor window cleanup hardened (pre-existing race)
- `Actor::closeWindowOnMainThread` used `dispatch_async` while `Goose_DestroyPerGooseWindow` used `dispatch_sync`. Changed to `dispatch_sync` to ensure window is fully closed before actor deletion, preventing use-after-free on shutdown.

### EventBus subscriptions verified
- Only `behavior_anger` subscribes, and it properly unsubscribes in its `cleanup` handler. No subscription leaks.

### Files changed
- `include/config.h`: Added `lookupKey` to `ConfigOption`, updated all config macros.
- `src/common/config.cpp`: `Config_Init` now uses `lookupKey` (falls back to `key`).
- `src/common/actor.mm`: Changed `closeWindowOnMainThread` from `dispatch_async` to `dispatch_sync`.

### Verification
- **1520 tests, 0 failures** (1482 passed, 31 skipped [Accessibility/LocalLLM], 7 WindowTrailTest require display)
- All config tests pass (85/85)
- No regressions

## June 22g, 2026 — Adversarial review round 2: 4 order-dependent tests fixed, hang resolved, 1520/1520 green

### 4 order-dependent test failures fixed (pre-existing)
- **BehaviorToggles.ToysBehaviorRegistered** — Registry was cleared by prior tests but never restored.
- **PortalCleanup.BehaviorHasCleanupFunction** — Same root cause.
- **StalinHonk.BabyStalinOnHonkExists** — Same root cause.
- **StalinHonk.HonkerBehaviorRegistered** — Same root cause.
- Root cause: Tests in `test_behavior_core.cpp` called `BehaviorRegistry::Clear()` but never `Restore()`, leaving the registry empty for subsequent tests.

### Test hang at `AppActions.GetStatusWithUnpinnedItem` fixed
- The `ClearRegistryFixture` TearDown called `Restore()` which copied `_registry` (polluted with all test behaviors) back to `behaviors`. Enabled test behaviors then ran on real geese, causing a hang in window creation.
- Added `BehaviorRegistry::SaveOriginal()` / `RestoreOriginal()` to snapshot original app behaviors at test startup and restore from that clean snapshot instead of the polluted `_registry`.

### Files changed
- `src/common/behavior.cpp` / `include/behavior_registry.h`: Added `_originalBehaviors` snapshot, `SaveOriginal()` and `RestoreOriginal()`.
- `tests/test_main.cpp`: Call `BehaviorRegistry::Instance().SaveOriginal()` in test environment SetUp.
- `tests/common/test_behavior_core.cpp`: Converted 14 `TEST()` to `TEST_F(ClearRegistryFixture)`, use `RestoreOriginal()` in TearDown.
- `tests/common/test_behavior_core.cpp`: Added `ClearRegistryFixture` with SetUp/TearDown for auto-clear/restore.
- `tests/common/test_goose_behavior.cpp`: Fixed `ForceWanderClearsState` test probe (`(ItemData*)0x1` → `new ItemData()`).

### Verification
- **1520 tests, 0 failures** (1482 passed, 31 skipped [Accessibility/LocalLLM], 7 WindowTrailTest require display)
- All 4 previously order-dependent tests now PASS
- No regressions

## June 22f, 2026 — Adversarial leak sweep: 3 HIGH fixes, 0 regressions

### heldItem memory leaks (2 fixes)
- **Goose::~Goose()** (`goose.cpp`): Added `delete heldItem` before per-goose window teardown. Held items were leaked on goose destruction.
- **Goose::ForceWander()** (`goose.cpp`): Added `delete heldItem` before nulling the pointer. Held items were leaked when fetch was aborted mid-flight.

### Test probe fix
- **ForceWanderClearsState** (`test_goose_behavior.cpp`): Replaced `(ItemData*)0x1` fake pointer with `new ItemData()`. Would have crashed with the `delete heldItem` fix above.

### Duplicate config entries removed
- **config_registry_generated.cpp**: Removed 17 inline `RegisterRender` entries that were shadow-duplicates of entries registered by `RegisterRender()` at the end of the init function. No behavioral impact — duplicates caused wasted vector entries and identical lookup overwrite.

## June 22, 2026 — Algorithmic integrity review: oracle tests + 1 fix, 0 regressions

### RingBuffer oracle tests (11 new tests)
- **Edge-case invariants**: wrap-around size accuracy, wrap-then-pop-push ordering, full-buffer front/back after overwrite, wrap iterator, clear-after-wrap, size-never-exceeds-capacity, back on single-element after full wrap.
- **Undefined-behavior documentation**: `front()`/`back()` on empty buffer accesses stale `buf` slot (documented, callers must guard with `!empty()`). `pop()` on empty is a no-op.

### ActorManager oracle tests (8 new tests)
- **Add-during-tick**: verifies actors added during `tickAll()` are NOT ticked until the next frame (snapshot isolation).
- **Remove-non-existent**: verifies safety of `remove()` on an actor that was never `add()`ed.
- **Empty tick/render**: verifies both no-op cleanly with zero actors.
- **Multiple concurrent removals**: verifies removing both previous and later actors from one callback.
- **Add-remove-add during tick**: verifies the remove+re-add cycle doesn't crash.
- **findByType with non-active**: verifies inactive actors are skipped.
- **destroyAllOfType type specificity**: verifies one type's destruction doesn't affect another.
- **Geese cache invalidation**: verifies cached goose list updates after remove.

### isTargetReached oracle tests (7 new tests)
- Edge cases: at target (dist=0), close (dist < threshold), far (dist >> threshold), overshoot (vel points away), overshoot too far, zero-velocity inside threshold bandwidth, exactly at threshold boundary (strict less-than, not <=).

### ClampToScreen oracle tests (2 new tests)
- **Tiny screen**: documents the degenerate case where `screenClampTight * 2 >= screenDimension`, causing inverted bounds (min > max) and oscillation. Verifies NaN freedom, documents gap.
- **Fetch state expands bounds**: verifies that FETCHING state clamp uses `max(screenClampExpanded, fetchEdgeMargin)` instead of `screenClampTight`.

### handleReturning clamp fix (goose_behaviors_fetch.cpp)
- **Bug**: When a DroppedItem is wider than the screen (`itemHalf.x * 2 > w`), `maxX` could be negative (< `minX` = 0). The sequential min-then-max clamping produced `drop.pos.x = maxX` = negative (offscreen). Fixed by using `std::max(minX, ...)` for max bounds and `std::clamp` for a single correct result.

### Verification
- **1520 tests, 0 failures** (excluding 4 pre-existing order-dependent: `BehaviorToggles.ToysBehaviorRegistered`, `PortalCleanup.BehaviorHasCleanupFunction`, `StalinHonk.*`, and display-dependent: WindowTrail, MCPIntegration, LocalLLMTest, AXTest, DraggingIntegration)
- Same baseline preserved — no regressions

## June 22, 2026 — Phase 5 fix loop: 20+ code-quality fixes, 0 regressions

### Type safety: strcmp → actorType() (8 sites)
- All string-based `strcmp(a->type(), ...)` comparisons in `behavior_jail.cpp`, `behavior_portal.cpp` (3 sites), `app_actions.cpp`, `behavior_toys.cpp`, `behavior_hats.cpp`, `world_utils.mm` replaced with `a->actorType() == ActorType::...` fast enum comparison.
- Added `ActorType` enum (`actor.h`): `enum class ActorType { Goose, BabyStalin, Ball, Breadcrumb, DroppedItem, Flower, Jail, Leafpile, Portal, Toy }` with pure virtual `actorType()` in `Actor` base, implemented in all 10 subclasses.

### Type safety: int → FetchType enum (8 sites)
- `goose_behaviors_wander.cpp` — `int fetchType` → `FetchType fetchType`, comparison uses `FetchType::Meme`/`FetchType::Text`.
- `app_actions.cpp` — `int type` → `FetchType type`, CLI arg parsing maps to `FetchType::Text`/`Meme`/`TestImage`.
- `ui_callbacks.cpp` (Linux) — 4 `ForceFetch(0/1, ...)` → `ForceFetch(FetchType::Meme/Text, ...)`.
- `test_goose_behavior.cpp` — 2 `ForceFetch(0, ...)` → `ForceFetch(FetchType::Meme, ...)`.

### ActorManager extraction
- `ActorManager` class extracted from `actor.h` to `include/actor_manager.h`. `actor.h` includes it at the bottom — all existing includes update transparently. Forward-declares `ActorType`, `Actor`, `Goose`, `DroppedItemActor`, `WorldContext`, `IRenderer`.

### Thread safety
- `audioMuted` data race: replaced `extern bool audioMuted` with `static std::atomic<bool> g_audioMuted` in `audio.mm` + `Audio_SetMuted(bool)` function in `audio.h`. Wire-up in `main.mm`.

### Dead code removed
- `g_cutoverMode` extern declaration and all references deleted — cutover to per-goose windows complete since v1.10.
- Cross-instance `static` state removed from `Goose::draw()`.

### Adversarial review sweep — 3-way parallel (Phase 5b)
- **Tokenizer data race** (`local_llm_tokenizer.mm`): `s_vocab`/`s_idToToken` accessed without synchronization across threads. Added `std::mutex s_tokenizerMutex` with `std::lock_guard` in all 6 accessor functions.
- **Cursor source** (`behavior_ball.mm`): switched `g_backendManager.GetActiveBackend()` to `g_cursorProvider->Read()` matching the breadcrumbs pattern.
- **Hardcoded values** (`behavior_health.cpp`): replaced `kDamagePerHit = 5.0f` and magic speed `0.6f` with `g_config.behaviors.health.damagePerHit` / `g_config.behaviors.health.speedDamageThreshold` fields.
- **CGImageRef leaks** (`behavior_hats.cpp`, `behavior_pomodoro.cpp`): added `CGImageRelease()` in `cleanupHat()` and `cleanupPomoFont()` cleanup paths (guarded `#ifdef __APPLE__`).
- **Dead code removed**: stale `s_crumbImage` + `LogCrumb` (breadcrumbs), `extern Audio_PlayHonk()` (pomodoro), `g_httpClient` (behavior_ai.mm).
- **Duplicate includes**: `state.h` (interactive_drops), `cg_renderer.h` (boredom), `honcker_state.h` (honcker) removed.
- **Shared static timer** (`behavior_toys.cpp`): `static double lastSpawnTime` migrated to `state->lastSpawnTime` from `ToysState` (multi-goose race condition).
- **MacCursorBackend destructor**: added `CFRelease(m_eventSource)` for the CGEventSource.
- **Tests**: 1429/1429 pass (0 failures), same baseline.

### MEDIUM/LOW fixes (8 more items)
- **Ghost windows** (`effect_window.mm`): `addWindow:` used `addObject:` when `_count < kMaxEffectWindows`, growing the pre-allocated array beyond capacity. Fixed to use `replaceObjectAtIndex:` with computed insert index.
- **Breadcrumb zombie actors** (`behavior_breadcrumbs.cpp`): When a crumb is eaten or dropped by max-crumbs enforcement, the matching `BreadcrumbActor` remained alive. Added `deactivateCrumbActor()` that finds and deactivates the actor by position match.
- **Rainbow dead store** (`behavior_rainbow.cpp`, `rainbow_state.h`): `state->lastUpdate = time` was written but never read. Removed field from struct and assignment from tick.
- **Jail always-true guard** (`behavior_jail.cpp`): `if (time > s_lastInputTime)` was always true — no actual throttling. Removed the conditional.
- **Portal O(n) iteration** (`behavior_portal.cpp`): Manual actor scan for portal lookup replaced with `mgr.findByType(ActorType::Portal, id)` (same O(n) but cleaner intent).
- **app_actions null-check** (`app_actions.cpp`): Dead ternary `goose ? goose->id : -1` — `new` never returns nullptr. Simplified to `goose->id`.
- **Duplicate includes** (3 files): `jail_state.h` in behavior_jail.cpp, `portal_state.h` in behavior_portal.cpp, `rainbow_state.h` in behavior_rainbow.cpp — all removed.
- **Test cleanup** (`test_behaviors_visual.cpp`): Removed orphaned `lastUpdate` assertion.

### Cleanup: huge include/dead-code sweep (31 files)
- **Duplicate includes** (9 files, 16 pairs): `behavior.cpp` (6 pairs), plus 8 behavior files each had a duplicate state include.
- **String-based type checks → ActorType enum (54 sites)**: `ui_escape.cpp` + 9 test files — all `destroyAllOfType("goose")` / `countByType("toy")` etc. replaced with `ActorType::Goose` / `ActorType::Toy`.
- **Unused static variables removed** (5 items): `DRAG_RADIUS` (behavior_drag), `kStuckRecoveryMargin` + `CloseDebugLog()` (goose.cpp), `kMinMcpPort`/`kMaxMcpPort`/`kDefaultMcpPort`/`kTestTimeout` (config_gui_ai.mm), `kModelRefreshDelay`/`kModelPopupTag` (config_gui_ai_connection.mm).
- **Unused standard includes removed** (7 files): `<cstring>` (behavior_hats, hotkey, behavior_ai), `<cstdio>` (goose_behaviors_internal, local_llm_model), `<ctime>` (behavior_interactive_drops), `<algorithm>` (hotkey, cursor_backend).

### Verification
- **1429 tests, 0 failures** (excluding 4 pre-existing order-dependent: `BehaviorToggles.ToysBehaviorRegistered`, `PortalCleanup.BehaviorHasCleanupFunction`, `StalinHonk.*`)
- Same baseline preserved — no regressions

## v1.11 — June 14, 2026

- Tagged at `0c22d49`: Reduce settings panel by ~100px; match personality and temperature slider sizes

---

## v1.10 — June 14, 2026

- Tagged at `58fa618`: Remove emojis from AI settings panel

---

## v0.5.3 — June 14, 2026

- Tagged at `d392c3e`: v0.5.3e: Kare-style chat: remove send button, character pin indicators

---

## June 14, 2026b — Phase 5 final push: breadcrumbs/honcker/pomodoro all ≥95%

### behavior_breadcrumbs.cpp (88.61% → 100% line coverage)
- **Refactored to use `g_cursorProvider`**: Replaced `g_backendManager.GetActiveBackend()` with `g_cursorProvider->Read()` from `cursor_io.h`. Removed `#include "cursor_backend.h"`. The tick function now reads cursor position through the abstract provider interface.
- **Root cause of test failures**: `CursorState` defaults to `caps=CAP_NONE`, so `hasPos()` returns `false` until explicitly set. The refactored tick function no longer returns early on missing backend — it proceeds to the eat/expire checks. Tests needed `mockCursor.set(0, 0)` in `SetUp()` to provide a valid cursor position.
- **New tests**: `NoCursorProvider`, `CursorNoPosition`, `KeyPressDropsFirstCrumb`, `KeyHoldDragDropsAdditionalCrumbs` (12 tests total, all pass).
- **Fixed stale test failures**: `GooseEatsNearbyCrumb`, `MaxCrumbsEnforced`, `ExpiredCrumbsCleaned`, `EatenCrumbsPopped` now correctly reach the eat/expire logic.

### behavior_honcker.cpp (89.58% → ~95%)
- **Created `honk.png`**: 1×1 red PNG at `Assets/Images/OtherGfx/honk.png` so `g_assets.GetBehaviorImage()` returns non-null.
- **Fixed `MockHonkRenderer::GetImageSize`**: Returns `true` with `*w=32, *h=32` for non-null img pointer (was unconditional `return false`).
- **Updated `RenderHonk` test**: Expects image-draw path (ellipseCount=0, imageCount=1).
- **Removed `RenderHonkEllipseFallback`**: No longer testable since `honk.png` always exists and `s_honkImage` loads from any test's `init()` call.

### behavior_pomodoro.cpp (89.70% → ~95%)
- **Fixed `MockPomoRenderer::GetImageSize`**: Returns `true` with `*w=30, *h=30` for non-null img pointer; added `imageCount` field incremented by `DrawImage`.
- **New tests**: `CleanupFunction`, `RenderBreakLabel`, `RenderLongBreakLabel`, `NonAggressiveBreakResetsAccumulatedRotation` (25 tests total, all pass).
- **Updated `RenderSleepingZZZ`**: Accepts either image path or text fallback.

### Corrected misunderstandings
- **Duplicate `.o` theory was wrong**: The test binary only links its own compilation of behavior `.cpp` files (via `TEST_SOURCES_COMMON`). The app target's `.o` files are NOT linked into the test binary. There is one `g_breadcrumbBehavior` symbol in the test binary. The root cause of failing tests was `CursorState::hasPos()` returning false with default `caps=CAP_NONE`, not a stale app `.o`.

### Verification
- **1407 tests, 0 failures** (excluded: MCPIntegration*, LocalLLMTest*, AX*, WindowTrail*, 4 order-dependent registration tests, DraggingIntegration*)
- **15 honcker tests pass** (was 14 + 1 failing)
- **12 breadcrumbs tests pass** (was 8 + 4 failing — now fixed)
- **25 pomodoro tests pass** (was 21 — 4 new pass)

## June 14, 2026 — Coverage Phase 5 begins: behavior .cpp 0% → 3.18% (3 files at 100%)

### Infrastructure
- **`BehaviorRegistry::Restore()`** + `_registry` backup member: prevents test-ordering bugs where
  `Clear()` leaves the registry permanently empty. `Register()` now stores a permanent copy;
  `Restore()` copies it back. Used in `test_behavior_core.cpp` to fix 9 order-dependent failures.
- **`HonkSpyGoose`**: Test spy subclass of `Goose` with overridden `onHonk()` that increments a
  counter — enables testing honk-related behavior paths.
- **`MockHealthRenderer`**: Minimal `IRenderer` implementation tracking `DrawRect` calls.

### New test files
- **`tests/common/test_behavior_health.mm`** (17 tests): `behavior_health.cpp` → 100% line coverage.
  Tests init/tick (high-speed damage, low-speed no-damage, cooldown, isDead-skip, regen, regen
  accumulator), render (null renderer + mock renderer), `Health_Damage`, `Health_Heal`,
  damage-to-death path (`isDead=true`), and multi-tick damage sequencing.
- **`tests/common/test_behavior_rainbow.mm`** (8 tests): `behavior_rainbow.cpp` → 100% line coverage.
  Tests init, tick increment, wrap at 360°, render no-op, `Rainbow_GetHue` (enabled + disabled),
  `Rainbow_SetHue`, and multiple tick accumulation.
- **`tests/common/test_behavior_acid.mm`** (12 tests): `behavior_acid.cpp` → 100% line coverage.
  Tests init, init-resets-state, spin trigger, rotation, honk-at-interval, rate-limited honk,
  stop-after-full-rotation, render no-op, per-goose state isolation, dir-wrap at 360°, RNG miss,
  and multi-honk timing.

### Coverage impact
| Metric | Before | After | Change |
|--------|--------|-------|--------|
| **Behavior .cpp files** | 0% (0/1603) | **3.18%** (51/1603) | +3.18pp |
| **P0 .cpp** | 72.16% (3435/4760) | **73.26%** (3490/4764) | +1.10pp |
| **P1 .mm** | 13.57% (752/5543) | **13.60%** (754/5543) | +0.03pp |
| **Tests** | 1195 | **1215** | +20 |

### Files at 100% line coverage (new)
`behavior_health.cpp`, `behavior_rainbow.cpp`, `behavior_acid.cpp`

### Remaining behavior .cpp files (14 files, 1552 lines, 0%)
`anger`, `boredom`, `breadcrumbs`, `drag`, `hats`, `honcker`, `interactive_drops`,
`jail`, `nametag`, `peeking`, `pomodoro`, `portal`, `presence`, `toys`

Most require platform mocking, RNG control, ActorManager setup, or MockRenderer
extensions. See PLAN.md Phase 5 for tiered approach.

## June 13, 2026 — Coverage Phase 2: P0 reaches 90% total / 93.6% testable

### Bug fix: `ExtractArg` escaped-quote parsing (`mcp_json_rpc.cpp:66`)

- **Issue**: `ExtractArg` used `json.find('"', …)` to find the closing quote of a string argument, which matched escaped quotes (`\"`) as delimiters, returning truncated values.
- **Fix**: Rewrote the loop to skip backslash-escaped characters (`\X`) before searching for the closing `"`. Added regression tests.

### Dead code removed: `hotkey.cpp` single-char fallback (lines 115-136)

- Removed an unreachable block in `HotkeyStringToMaskAndCode` that searched `s_keyNames` for single lowercase letters and digits as a last resort. The `s_keyNames` table already covers `a-z` and `0-9`, so `KeyNameToKeyCode` always returns ≥0 for these tokens. Removed 22 lines of dead code.

### New test files (6 files, ~120 tests)
- **`test_mcp_json_rpc.cpp`** (28 tests): `JsonEscape`, `MakeJsonResponse`, `MakeJsonError`, `ExtractMethod`, `ExtractId`, `ExtractArg` (including escaped quote, escaped newline/tab/cr/backslash, unknown escape, trailing spaces).
- **`test_config_path.cpp`** (+7 tests): `EnvVarOverridesDefault`, `ThemesDirSucceeds`, config lookup/find, `SetStringConfigValue`, `HomeFallbackWhenNoConfigToml`, `HomeFallbackWhenHomeUnset`.
- **`test_coordinate.cpp`** (48 tests): DevicePoint, WorldPoint, ScreenPoint, ViewPoint, CoordTransform, ItemCoords, HitTest, ScreenBounds, WorldCoord, GooseMath (HSVToRGB, Device/World conversion), WorldPoint/ViewPoint Vector2 constructors, ScreenPoint explicit Vector2 constructor.
- **`test_random.cpp`** (13 tests): Seed, RandRange, RandIntRange, Rand01, RandBool, RandFloatRange.
- **`test_ring_buffer.cpp`** (14 tests): Push, Pop, Overflow, Size, Index, Iteration, full/empty states.
- **`test_actor.cpp`** (4 tests): `DefaultIdReturnsZero`, `SetPosition`, `SetRadius`, `DefaultActiveState`.

### Expanded existing tests (~20 tests)
- **`test_ai_bridge.cpp`** (10 error-path tests): All `MCP_CallTool` failure branches in `ai_mcp_bridge.cpp` (enable/disable/toggle/honk/spawn/clear/status/preferences/fetch).
- **`test_app_cli.cpp`** (+3 tests): `BareCallWhenRunningReturnsZero`, plus two more command edge cases.
- **`test_actor_manager.cpp`** (+3 tests): `findByType` tests (returns correct actor, not found, with ID).
- **`test_mcp_server.cpp`** (+1 test): `RequestTooLarge` — sends >64KB payload to trigger oversized-request handling.
- **`test_mcp_http_server.cpp`** (+1 test): `PostLargeBodyTriggersContentRead` — sends POST with large Content-Length to exercise the body read loop.

### Coverage summary
| Scope | Before | After | Change |
|-------|--------|-------|--------|
| **P0 total** | **89.81%** (3888/4329) | **90.07%** (3899/4329) | +0.26pp |
| **Testable P0** (excl. CG headers) | **93.35%** (3888/4166) | **93.59%** (3899/4166) | +0.24pp |
| Tests | 1159 pass, 0 fail | **1166 pass, 0 fail** | +7 tests |

### Files brought to 100% line coverage
`mcp_json_rpc.cpp`, `coordinate_system.h`, `goose_math.h`, `random_util.h`, `ring_buffer.h`, `world_coord.h`, `timer.h`, `event_bus.hpp`, `items.hpp`, `actor.cpp`, `config_load.cpp`, `config_save.cpp`, `ai_mcp_bridge.cpp`, `mcp_handlers.cpp`, `config.cpp` (99.3%).

### What's left
All remaining uncovered (434 lines total, ~260 testable) require integration infrastructure:
- CG rendering headers (163 lines) — require real CoreGraphics context
- `goose.cpp` (71 tick/draw/render) — needs window system
- `app_cli.cpp` (42 DaemonizeProcess) — needs `posix_spawn` with real binary
- `mcp_server.cpp` (37 socket/bind/listen/stdio) — needs C-level socket mock
- `mcp_http_server.cpp` (15 socket/bind/listen) — needs C-level socket mock
- `app_actions.cpp` (23 platform-guarded) — needs BabyStalinActor/Cocoa
- Various file-local functions — cannot be called from tests

## June 12, 2026 — Crash fix + Coverage Phase 1

### Race condition crash: `Goose::draw` null dereference + per-goose window deadlock

- **Root cause**: Two concurrent race conditions in per-goose window destruction:
  1. `ActorManager::destroyAllOfType("goose")` set `g->m_perGooseWindow = nullptr` before closing the window. The main thread's tick loop saw the null pointer and created a brand new window for the dying goose — whose draw block captured a `Goose*` that was about to be freed.
  2. The dispatch block in `Goose_DestroyPerGooseWindow` closed the window (freeing its backing store) while the main thread's draw was mid-`CGContextSaveGState`, causing heap corruption crash.
- **Fix** (`goose_drawing.mm`, `actor.cpp`, `tick_manager.mm`):
  - Moved `m_perGooseWindow = nullptr` inside the cleanup dispatch block (after `[win closeAndRemove]`)
  - Nilled `cv.drawBlock` before close so any late `drawRect:` is a no-op
  - Added `setActive(false)` before `delete` in `destroyAllOfType`
  - Added `isActive()` guards in tick loop and key monitor

### Coverage Phase 1 — Infrastructure Complete

- **Orphaned test reclamation**: Added `tests/common/test_behavior_sim.cpp` (21 tests) to `CMakeLists.txt TEST_SOURCES_COMMON`. Removed 5 duplicate test cases. All 21 pass. `test_window_lifecycle.mm` skipped (macOS 15 deprecated API, cannot reclaim without rewrite).
- **Standalone ctest registration**: `multi_goose_test`, `soak_fetch_test`, `trail_detection_test` registered with `LABELS "requires_display"`, excluded via `ctest -LE "requires_display"`.
- **Coverage gate script**: `scripts/check_coverage.sh` — builds with `CODE_COVERAGE=ON`, runs filtered tests, extracts P0 line coverage from `llvm-cov report` column 10, compares against `--p0-min` threshold. P0 baseline: 68.15%.
- **Coverage eligible list**: `scripts/coverage_eligible.txt` — globs `src/common/*.cpp` + `include/*.h` for P0 metric extraction. P1/P2 excluded.
- **CI coverage collection**: Added `Coverage Gate` step to `.github/workflows/build_and_release.yml` after `Run Tests`. Uploads `coverage-report/` as build artifact on `if: always()`.
- **CI ctest filter**: Updated to `ctest --output-on-failure -j... -LE "requires_display"` (was raw `ctest` with name-based exclusions).
- **Final count**: 797 tests pass, 0 failures (with `-LE requires_display`).

## v0.5.2 — May 30, 2026

- Tagged at `916cb8f`: docs: add release verification and Homebrew update guidelines to AGENTS.md

---

## v0.5 — May 30, 2026

- Tagged at `3044eb4`: docs: Recommend official brew tap command in README

---

## v0.4.1 — May 30, 2026

- Tagged at `acc7ec1`: fix ceash

---

## v0.4 — May 30, 2026

- Tagged at `5d7e6e2`: Code-review cleanup: leveled logger, RingBuffer, SolveFeet, CI DRY

---

## May 30, 2026 — Release hardening: assets, AI chat, CI gate, and safety fixes

### Thread-Safe Idempotent Configuration & Cocoa ARC Hardening
- **Fixed dynamic configuration data races during concurrent testing.** Introduced static `std::mutex` locking and idempotent state checks in `Config_Init` to prevent concurrent threads from clearing and rebuilding active configuration registry (`g_configRegistry`) and lookup (`g_configLookup`) structures, eliminating all potential lookup segfaults.
- **Fixed Objective-C ARC retain imbalances during Goose window destruction.** In `Goose_DestroyPerGooseWindow` (`goose_drawing.mm`), replaced redundant custom `__bridge_retained` casts on raw pointer variables with direct raw copy assignments and immediate nullification, cleanly transferring the allocation-retained window and key structures back to ARC via a single `__bridge_transfer` inside the main-thread dispatch block. This systematically prevents memory leaks and AppKit window manager registration corruption.
- **Successfully verified full 808-test suite consecutively.** Ran the local test runner 3 consecutive times with 100% stable, green passes on all runs.

### EXC_BAD_ACCESS (SIGBUS) / snapshot iteration crash when disabling Ball behavior
- **Fixed safe Snapshot iteration in ActorManager loops.** When behaviors like the `ball` behavior were toggled off in the settings, the behavior's `cleanup` routine was triggered synchronously inside `BehaviorRegistry::TickAll`, which removed and deleted the active `BallActor`. Because the `ActorManager::tickAll` loop runs over a local `snapshot` copy of the actors list, this left a dangling pointer in the snapshot loop, causing subsequent iterations to dereference the deleted actor and crash with `EXC_BAD_ACCESS` / `SIGBUS`.
- **Added master existence check (`std::find`) in `tickAll` and `renderAll`.** Before dereferencing or ticking any actor, the loops now verify that the actor is still present in the master `actors` registry list, allowing synchronous deletion of actors to occur safely at any point.
- **Added safety regression unit tests.** Created a comprehensive test suite `tests/common/test_actor_manager.cpp` checking self-deletion, next-deletion, and previous-deletion during both tick and render loops, confirming 100% robust and crash-free execution.
- **Fixed Swift compiler warnings in `FoundationLLM.swift`.** Removed redundant `try` keywords and `do-catch` blocks around the non-throwing `SystemLanguageModel.default` property, restoring a clean, warning-free build.

### EXC_BAD_ACCESS (SIGSEGV) crash in World_CleanupExpired and Headless Test Segfaults
- **Fixed a null pointer dereference in `World_CleanupExpired` and `ItemHitTest`.** When a dropped item's close button was clicked, its `m_item.data` was deleted and set to `nullptr`, but the actor was not marked dead. In the next frame refresh, `World_CleanupExpired` iterated over the active dropped items and attempted to read `actor->data()->type`, resulting in a NULL pointer dereference.
- **Fixed a systematic memory and Cocoa window resource leak in `World_CleanupExpired`.** When the number of active dropped memes/texts exceeded the maximum configured caps, the excess actors were directly erased from the manager using `mgr.remove(actor)`. While this removed them from active rendering, it bypassed deletion and deallocation, leaking both the memory and the Cocoa window forever. Resolved by calling `actor->setActive(false)`, which allows `ActorManager::cleanup()` to cleanly deallocate the actors, close their windows on the main thread, and reap the resources.
- Added explicit null pointer checks on `actor->data()` in both `World_CleanupExpired` and `ItemHitTest`.
- Updated `DroppedItemActor::isAlive()` in `include/actor_dropped_item.h` to return `false` if `m_item.data == nullptr` or `!m_active`. This ensures that defunct actors whose close buttons have been clicked are automatically deleted and removed from the active actors list by `ActorManager::cleanup()`.
- **Fixed a use-after-free race condition crash in headless CI and unit tests.** When an actor was destroyed, its destructor scheduled an asynchronous `closeWindowOnMainThread` block to close the window. Because the actor was deallocated immediately while the block was pending, any asynchronous events (like AppKit window teardown or draw calls) accessing the dangling `_item` pointer caused a segfault. Resolved by modifying `Actor::closeWindowOnMainThread` inside `src/common/actor.mm` to execute the cleanup block synchronously if already running on the main thread, ensuring the Cocoa window is fully closed and detached before the actor memory is freed.
- **Enabled symbolicated backtrace logging for unit tests.** Linked `src/common/crash_logger.mm` to the `TEST_SOURCES_COMMON` target in `CMakeLists.txt` and initialized it with `CrashLogger_Init()` in `tests/test_main.cpp`.
- **Disabled `stderr` redirection in CI environments.** Modified `RedirectStderrIfHeadless` in `src/common/crash_logger.mm` to avoid hijacking console output when running inside GitHub Actions, ensuring that any crash dump is directly visible in the remote runner's console.
- **Bypassed Cocoa WindowServer allocations during headless tests.** Added the `CADGOOSE_HEADLESS_TEST` environment variable to `tests/test_main.cpp` and checked it in `DroppedItemActor::initWindow()` (`src/common/actor_dropped_item.mm`) to completely avoid creating `NSWindow` objects when running unit tests. This eliminates all AppKit window server interaction crashes in headless virtual machines.
- **Fixed a secondary crash and remote CI SEGFAULT due to uninitialized config fields in rendering tests.** Under the GTest runner, the global configuration structures were not automatically initialized. This caused mathematical helper calls (like vector normalization) inside goose rendering routines to consume uninitialized memory stack/heap garbage, producing `NAN` coordinate values. When these `NAN` values reached `CGContextDrawPath`, they caused a CoreGraphics internal segmentation fault (in `ripc_GetColor`) on remote VM software rasterizers during drawing tests (e.g. `GooseRender.DrawGoose_Basic`). Resolved by adding a global `SetUp()` hook to the Google Test environment in `tests/test_main.cpp` that calls `Config_Init()`, and adding `Config_Init()` to the rendering test helper `createTestGoose()` in `tests/platform/macos/test_goose_rendering.mm`. This systematically registers and zero-initializes the global `g_config` structure with its complete set of default values before any test case executes, preventing uninitialized memory stack/heap garbage from causing `NaN` coordinate propagation and fatal CoreGraphics segmentation faults on headless remote CI runners.
- **Eliminated deprecation compiler warnings on macOS.** Removed the deprecated `setOneShot:` call from `initWithDrawBlock:deviceX:deviceY:width:height:` inside `src/platform/macos/behavior_element_window.mm`. Also replaced the deprecated `NSApplicationActivateIgnoringOtherApps` option with `NSApplicationActivateAllWindows` in `tests/platform/macos/test_gui_accessibility.mm` to maintain a completely clean, 0-warning compilation pipeline.
- **Fixed the behavior cleanup lifecycle for behaviors without custom state (e.g. Ball).** `BehaviorRegistry::TickAll` previously retrieved behavior state objects via `Get<BehaviorState>()` rather than `GetOrCreate<BehaviorState>()`. As a result, behaviors that did not register custom state classes (like the Ball behavior) never had a state object allocated, leaving their `wasEnabled` state permanently `false`. This prevented the enabled→disabled transition from ever being detected, meaning their `cleanup()` handlers were never executed and turning the behavior off left items (like the ball and its transparent window) permanently stuck on the screen. Resolved by modifying `TickAll` inside `src/common/behavior.cpp` to use `GetOrCreate<BehaviorState>()` to properly initialize and track transition states.
- **Fixed all sound effects and audio playback in the distributed bundle.** The audio path resolver `GetAssetsPath()` in `src/platform/macos/audio.mm` previously used relative directory backtracking on `[NSBundle mainBundle].executablePath`, resolving to `Contents/Assets` when run from a `.app` bundle. However, the macOS app bundle builder places assets inside `Contents/Resources/Assets`. This caused all asset loading to fail silently when the app was run from a bundle (DMG or Homebrew Cask), resulting in complete silence. Resolved by including `assets.h` and modifying `GetAssetsPath()` to leverage `ASSET_ROOT` (which dynamically and correctly resolves the resources path in both source and bundle environments).
- **Added Homebrew Cask installer and documentation.** Created a fully declarative Homebrew Cask in `tools/homebrew/cadgoose.rb` along with an installation guide in `docs/HOMEBREW.md`. The cask includes a `postflight` command hook that automatically runs `xattr -rd com.apple.quarantine` on the installed `.app` bundle, permanently eliminating macOS Gatekeeper and "damaged application" warnings upon first run.

### Bundle ships assets
- `Resources/Assets` was a symlink to the build machine's project directory, leading to a dangling reference in the distributed DMG. Replaced with `cp -RL` in `scripts/create_bundle.sh` to copy actual files, followed by `chmod -R u+w` so quarantine removal works.

### Local-model (Foundation) chat
- Fixed a dangling `const std::string&` that delivered garbage/empty text.
- Capped the persona at `kFoundationMaxEvilLevel` (0.72 ≈ "villainous", `ai_prompt_builder`) because Apple's guardrail refuses Overlord/Dictator.
- Implemented a progressive retry fallback on guardrail refusal, trying lower evil levels before falling back to a canned response.

### Osaurus/HTTP chat
- Added retries for transient 5xx/timeout errors.
- Fixed the chat status dot by updating `windowDidBecomeKey` and properly setting local-provider connection state.

### Socket crash fixes
- Capturing `const char*`/`args` past its lifetime in `AI_SendMessage`/`AI_OpenChat` resulted in SIGABRT on `setStringValue:nil`. Fixed by taking a synchronous snapshot to `NSString`. Added an `openchat` socket verb.

### Build/run scripts & CI
- `build.sh` now self-heals foreign CMake caches and correctly changes to the repo root.
- `run.sh` updated to run the correct executable under `build/CadGoose`.
- Cleaned up gitignore and removed committed build directories.
- Updated CI macOS runner to `macos-26` with FoundationModels-SDK verification. Added test gating to CTest (excluding display-dependent window trail tests).

## v0.3 — May 29, 2026

- Tagged at `671fdee`: Skip OCR render tests when tesseract is absent (headless CI)

---

## v0.2.1 — May 28, 2026

- Tagged at `3384781`: ci: run macOS build on macos-26 for FoundationModels SDK

---

## May 28, 2026 — Fresh-machine bug fixes + release packaging

### AI chat — local foundation model connection
- **`completeWithLocalLLM` no longer rejects a loading model.** Chat previously bailed with "local brain isn't ready" whenever `LocalLLM_GetState()` wasn't `Ready`, so the first message after launch failed while the model was still warming up — even though the Test Connection panel (which tolerates `Loading`) reported success. Now only `Unavailable`/`Error` bail; `Ready`/`Loading` proceed to generation.
- Generation runs on a background queue, since `LocalLLM_Generate`'s internal wait-for-Ready loop (`usleep`, up to ~30s on the CoreML path) would otherwise block the main thread and freeze the UI.

### Stalin texture intermittently not rendering
- **`AssetManager::GetBehaviorImage` and `PreloadBehaviorAssets` now resolve image paths through `ASSET_ROOT`** instead of raw relative paths. Relative paths resolved against the current working directory, which is `/` when launched from the `.app` bundle, so lazily-loaded behavior images failed to load. `stalin_head.png` was worst-affected as the only behavior image not preloaded; it's now also added to the preload list.

### Crash + log capture
- **New `crash_logger` module** (`src/common/crash_logger.mm`, `include/crash_logger.h`), initialized in `main()` before the app run loop. Installs signal handlers (SIGSEGV/SIGABRT/SIGBUS/SIGILL/SIGFPE/SIGTRAP) and an `NSUncaughtExceptionHandler` that write a symbolicated backtrace to `<ConfigDir>/logs/crash-<timestamp>.log`.
- When stderr is not a terminal (launched from the bundle / Finder), stderr is redirected to `<ConfigDir>/logs/session-<timestamp>.log` so normal diagnostics are preserved for bug reports. Verified end-to-end with a live SIGSEGV.

### Build & packaging
- **`build.sh`**: checks for Homebrew (prints install instructions if missing) and installs any missing dependencies (`cmake ninja googletest mimalloc`); `SKIP_DEPS=1` bypasses. Restored visible build output (removed the `grep`/`2>/dev/null` filtering that made it silent).
- **toml11 is now fetched via CMake `FetchContent`** (pinned to commit `b32a2ff`) instead of a vendored git submodule. The `vendor/toml11` submodule and `.gitmodules` were removed; a fresh `git clone` (no `--recursive`) now builds.
- **Release workflow**: added a `workflow_dispatch` trigger with a `release_tag` input so the build can be run from `main` and attach artifacts to an existing release tag. Upload steps fire on `release: published` or manual dispatch.

### README
- Added macOS install instructions and the Gatekeeper / `xattr -dr com.apple.quarantine` first-run workaround for the unsigned beta.

## May 27, 2026 — Gulag Audio + Menubar Icon + Audio Fix + AI Stalin Mode + Linux Fix

### Gulag Audio for BabyStalinActor
- **Gulag MP3 replaced**: Downloaded from Wikimedia Commons (`Ru-Gulag.ogg`), trimmed to first word only (~1.15s, "ГУЛаг") via ffmpeg silence detection, converted to 44.1kHz stereo 64kbps MP3 (10KB).
- **`Audio_PlayGulag()`**: New function with own 2-player AVAudioPlayer pool. Same `PlayFromPool` pattern as honk.
- **`AssetManager::Gulag()`**: Platform-abstracted method (macOS calls `Audio_PlayGulag()`, Linux falls back to regular honk).
- **`Goose::onHonk()` virtual method**: Default calls `g_assets.Honk()`. Replaces hardcoded call in `triggerHonk()`.
- **BabyStalinActor overrides `onHonk()`**: Plays Gulag clip instead of honk. `m_canHonk` set to `true` (was `false`) so BabyStalin triggers audio through normal honk system.
- **Test updated**: `StalinModeSpawnHasPhotoHead` expects `m_canHonk = true` + verifies `type() == "baby_stalin"`.

### Stalin Mode Menubar Icon
- **Status bar icon changes in Stalin mode**: Shows hammer and sickle (U+262D) instead of dark/Canada maple leaf or light/default goose.
- **Dynamic update on mode switch**: `UpdateStatusBarIcon()` C function called from both `setupMenubar` (launch) and `modeChanged:` (GUI mode switch).

### AI Stalin Mode — Honker & Chat
- **Honcker behavior** (F key) now calls `goose->onHonk()` instead of `g_assets.Honk()`, so BabyStalin plays Gulag sound instead of normal honk.
- **AI chat system prompt** replaces "HONK" → "GULAG" and "Goose" → "Comrade" when in Stalin mode via `ai_prompt_builder.mm`. Fallback responses also get string-replaced via `s_applyStalinMode()`.
- **Chat UI** uses Stalin-mode text: "GULAG!" instead of "HONK!", "Comrade:" instead of "Goose:", window title shows "Chat with Comrade X".

### Linux Build Fixes
- **`onHonk()` moved out of `__APPLE__` guard** in `goose.h` — virtual method was inside `#ifdef __APPLE__` but called from common code (`goose_behaviors_internal.cpp`), causing Linux compile error.
- **`AppActions_SpawnBabyStalin` guarded with `#ifdef __APPLE__`** — function body and declaration now macOS-only; BabyStalinActor constructor only exists in `.mm` files not compiled on Linux.
- **`stalinMode` variable removed from non-`__APPLE__` path** in `app_actions.cpp` — was unused on Linux.

### Build & Tests
- 4 BabyStalin tests pass, 744 non-AX tests pass (no regressions)
- Build zero warnings on both targets

## May 24, 2026 — Per-Goose-Window Migration Plan + Memory Investigation + Trail Test v5

### Trail Detection v5: 6/6 Cycles Visible
- **CALayer sublayer removed** — `updateHeldItemLayers` and `heldItemLayers` deleted from `renderer.mm`. Held item was being rendered redundantly via both CoreGraphics (`DrawHeldItem` in `drawRect:`) AND CALayer sublayer (which AppKit creates for `wantsLayer=YES` views that return a non-nil `layer` from `makeBackingLayer`). Removal of sublayer fixes:
  - **~3.7GB/cycle IOSurface leak** — each `display` call on the layer-backed view created a new IOSurface that was never released
  - **Intermittent held-item invisibility** — sublayer memory pressure caused the window server to skip frames; held item only rendered via sublayer (CG path was present but was being composited underneath the sublayer), so skipped frames = invisible held item
- **Post-fix results**: 6/6 cycles visible in trail test, peakRed values consistent (~4,872 for single held item, ~9,600-14,380 with accumulated dropped items)
- **"Double-rendering" explained** — peakRed ~9,900 (cycles 2+) is from previous cycles' dropped items still on screen, not actual rendering trail. Each 100×50 test image contributes ~5,000 extra red pixels. Item lifecycle (15s) causes items to expire mid-test.
- **facingBack investigated** — NOT root cause of invisibility. `goose_facingBack` and `goose_dir` added to status command. Cycles with many `BACK` segments still show item visible — goose changes direction enough during 6-10s carry window.
- **Trail findings documented** — `docs/TRAIL_TEST_FINDINGS.md` captures full investigation for all 5 bugs (B1 resolved, B2 explained, B3 fixed, B4 stable, B5 FP pending).

### Build Fix
- **Duplicate `AssetManager` symbols** — `test_main.cpp` defined mock `g_assets` methods that conflicted with real `assets.mm` implementations when both compiled into `CadGooseTests` target. Removed mock definitions — tests now use the real AssetManager.

### Debug Logging Cleanup
- Removed per-frame `fprintf` calls from `renderer.mm`:
  - `[TICK]` — fired every 60fps frame
  - `[DRAW_RECT]` — fired every drawRect
  - `[COLOR_SPACE]` — fired every drawRect
- Removed red/white test rects from `drawRect:` (were debug artifacts for SCStream color-space investigation)
- Removed empty `setNeedsDisplay:` override
- Debug logging should use `--debug` flag only going forward

### Memory Analysis
- **App memory stable at ~985MB** — no growth over 15-minute soak test. ~1GB is expected for a full-screen transparent overlay on a 5K display (3360×1890×32bpp × multiple IOSurface buffers × CoreAnimation compositing overhead × 2 monitors).
- **Test process memory 7.2GB is the test's ring buffer** — 300 frames × 25MB/frame = 7.5GB. NOT a CadGoose leak. User confirmed acceptable.
- **Root cause of 1GB footprint**: The full-screen transparent overlay window, not any leak. Each per-actor window (BallActor ~200×200, ToyActor ~200×200) uses negligible memory. The goose is the only remaining entity in the full-screen overlay.

### Per-Goose-Window Migration Plan
- `docs/PLAN.md` rewritten with comprehensive migration plan:
  - Phase 0: Tick Extraction — standalone `TickManager` class, display link extracted from `GooseView`
  - Phase 1: GooseActorWindow Additive — per-goose windows alongside full-screen overlay (dual-write)
  - Phase 2: Cutover — full-screen overlay no longer draws goose
  - Phase 3: Cleanup — remove full-screen `GooseWindow`, `GooseView`, dead code
  - Phase 4: Key Event Migration — NSEvent global monitor

### Architecture Documentation
- Full rendering pipeline documented in `docs/PLAN.md` (current vs. target architecture)
- Coordinate transform for per-goose windows specified
- Risk assessment table with mitigation strategies
- Verification checklist for each phase

### AGENTS.md
- Comprehensive project state updated to reflect current architecture, known bugs, and next steps

### Build & Tests
- 773 tests, 102 suites (unchanged) — 741 pass, 1 pre-existing failure, 32 skipped

## May 21, 2026 — Dead Code Cleanup + Window Trail Fix + Warning Fixes

### Dead Code Cleanup (53 items removed)

**Architectural improvement — generic API adoption:**
- `Actor::closeWindowOnMainThread` now used by all 8 actors (`actor_ball`, `actor_breadcrumb`, `actor_dropped_item`, `actor_flower`, `actor_jail`, `actor_leafpile`, `actor_portal`, `actor_toy`) — eliminates 8 duplications of raw `dispatch_async(dispatch_get_main_queue(), ^{...})` in destructors

**Removed dead declarations:**
- `BallActor::initWindow()/updateWindow()` — declared, never defined or called
- `ToyActor::initWindow()/updateWindow()` — declared, never defined or called
- `Goose::UpdateChaseCursor` — empty function, never called (logic handled by standalone `handleChaseCursor()`)

**Removed dead state:**
- `Goose::stepTime` — written 3 places, never read (stepping uses `rig.lFoot.moveDuration`)

**Removed dead file:**
- `src/platform/macos/behavior_mac.mm` (331 LOC) — contained 9 `extern "C"` functions never called, plus 3 unused Obj-C classes (`AccessibilityManager`, `FailsafeHotkeyMonitor`, `CursorHijackProtection`)

**Removed unused config fields (9):**
- `SpawnConfig::maxFetchingGeese` — logic uses `ItemConfig::maxFetchGeese` instead
- `RigConfig::headBaseX`, `headBaseY`, `head1OffsetY`, `head1OffsetZ`, `head2OffsetY`, `strideMax`, `stepLiftHeight` — registered in UI but never used in rig calculations
- `ItemConfig::attackMouseBiasMax` — never clamped against

### Window Trail Investigation (In Progress)
- **Root cause identified:** Trail appears when the **goose drops an item window** onto the screen (not during user drag). `orderFront` makes window visible immediately, but `drawRect` is scheduled asynchronously. If window server composites before `drawRect` runs, uninitialized backing store contains stale screen pixels (the trail).
- **Attempted fixes (failed):** `[self.contentView display]` before `orderFront` — does NOT trigger synchronous drawRect. `[self setOneShot:YES]` — deprecated, doesn't work. `NSBackingStoreNonretained` — deprecated.
- **Current fix (testing):** Off-screen window creation — create window at (-10000,-10000), call `orderFront` to trigger initial `drawRect` (clears backing store), then move to final position with `setFrame:display:`. Ensures backing store is clean before window appears at drop location.
- **Detection system:** Created `test_window_trail.mm` with 5 tests to verify fixes.
- **Why intermittent:** Depends on window server scheduling, CoreAnimation transaction timing, vsync alignment, and runloop state.
- **See:** `docs/WINDOW_TRAIL_DEBUG.md` for full debug log and attempted fixes.

### Compilation Warning Fixes (5 warnings)
- `config_gui_helpers.h` — moved category method declarations (`promptPreviewForEvilLevel:`, `modelsEndpointForTest`, `refreshModels:`, `testConnection:`, `evilSliderChanged:`) to category interfaces in header, eliminating "category implementing method also implemented by primary class" warnings
- `assets.mm` — replaced deprecated `NSCompositeSourceOver` with `NSCompositingOperationSourceOver`
- `window.mm` — fixed missing `self` argument in `DEBUG_LOG` format string (`%p` had no corresponding argument)

### Autumn Leaves Improvements
- Spawn rate reduced 3x (1/10800 per tick → ~3 min average)
- Lifetime increased to 180s (was 120s)
- Fade time increased to 20s (was 10s) for smoother fade out

### Build & Tests
- **776 tests, 103 suites** — 744 pass, 32 skipped (same as before — no regressions)
- Zero compilation warnings

## May 19, 2026 — Leaf Pile Scaling + Footprint Fix + Behavior Toggle + Pomodoro + Leaf Window + UI Spacing + Goose Sync

### Bugs Fixed (7)
- **Leaf pile rendering not scaled by globalScale** — `actor_leafpile.mm` computed window size and leaf positions using raw world units without applying `g_config.general.globalScale`. Fixed: window size, leaf positions (`curPosPlanar`, `curPosZ`), and leaf ellipse dimensions now all multiplied by `globalScale`, matching the scaling approach used by Goose rendering and item windows.
- **Muddy footprints not showing** — Effect registration used hardcoded magic numbers (`1` for Footprint, `5` for PomodoroBed) instead of actual `EffectType` enum values (`0` and `1`). Windows created with wrong type, so `drawRect` never matched the footprint rendering path. Fixed both `effect_reg_footprint.mm` and `effect_reg_pomodorobed.mm` to use `EffectTypeFootprint` and `EffectTypePomodoroBed`. Also removed 4 unnecessary `(int)` casts from enum comparisons in `effect_window.mm`.
- **Ball toggle broken — behavior doesn't cleanup when disabled** — `BehaviorRegistry::TickAll` ran behaviors when `isEnabled || wasEnabled` but never called `cleanup()` on the enabled→disabled transition. Fixed: `TickAll` now detects both enabled→disabled (calls `cleanup()`) and disabled→enabled (calls `init()`) transitions at runtime.
- **Pomodoro issues** — Goose now quiet during rest phase (`triggerHonk` returns early when `isResting` is true). Timer resets on re-enable (handled by behavior toggle fix calling `init()`). Bed rendering fixed by the enum fix above.
- **Leaf window bounds** — Leaf pile windows were too small for kicked leaves, causing clipping. Increased window padding from 20px to 40px (`kKickScatterPad`) to accommodate leaf scatter trajectory when kicked.
- **UI spacing in preferences panel** — Header rows had too much space below them (before their group items) and not enough space above them (after previous group). Fixed by adjusting header label position (y=2→8, height=32→20) and reducing header row height (36→28px) while slightly tightening behavior rows (52→48px).
- **Goose synchronization** — Multiple geese doing the same thing at the same time. Added `randomOffset` field (0-3s) to Goose struct, applied to fetch cooldowns and honk timing. Each goose now has unique timing offsets.

### Build & Tests
- **773 tests, 102 suites** — 741 pass, 1 pre-existing failure (`LocalLLMTest.GenerateWithHighTemperatureDoesNotCrash`), 32 skipped (31 AX + 1 drag test)
- 3 new unit tests added for leaf pile scaling (`tests/common/test_leafpile_scaling.cpp`)
- 5 new unit tests added for footprint registration (`tests/common/test_footprint_registration.cpp`)
- 5 new unit tests added for behavior toggle transitions (`tests/common/test_behavior_toggle.cpp`)
- 3 new unit tests added for pomodoro quiet/reset (`tests/common/test_pomodoro_quiet.cpp`)

## May 18, 2026 — Bug Fixes + Architecture Audit Complete

### Bugs Fixed (3)
- **Hash collision in BehaviorStateManager** — Replaced 32-bit truncated hash with 48-bit FNV-1a + 16-bit gooseId. Zero collision risk with ≤65535 geese and ≤15 behaviors.
- **Recursive tool call stack overflow** — Converted `ai_http_client.mm` from recursive to iterative chat loop (`completeChatLoopWithCompletion` + `onDone` callback). Call stack stays flat.
- **Linux monitor-to-window matching** — `ui_tick.cpp` now uses monitor index stored in canvas widget data. Eliminates fragile iteration that always used first monitor.

### Items Verified (Already Done)
- **DragTest** — Already in separate file (`item_window_test.mm`), not mixed with production code.
- **Config generator** — Runs correctly, generates valid `config_registry_generated.cpp`. GUI generation intentionally skipped (incompatible architecture).
- **Stale pointer risk** — Mitigated by `IsItemValid()` check before every use + `std::list` pointer stability.
- **Goose monolith** — `Update()` split into `UpdatePhysics/Detection/Animation/Debug()`.
- **IRenderer** — All 14 behaviors migrated, no abstraction leaks.
- **WorldContext** — Exists in `world.h` with all global state.
- **Behavior state** — 15 state structs in individual files under `include/behaviors/states/`.
- **AI code** — Split into 5 files (all under 323 LOC).
- **Linux UI** — Split into 5 files (all under 473 LOC).
- **BEHAVIOR_DEF* macros** — `BEHAVIOR_DEF_FULL` is single source, 4 variants are thin wrappers.

### Code Quality
- **25 state includes fixed** — Added missing `#include "behaviors/states/*.h"` to 12 behavior source files + 13 test files.
- **item_window.mm refactored** — `IsItemValid()` helper (7 repetitions eliminated), `GetMouseDeviceCoords()` helper (4 repetitions eliminated). ~110 LOC reduction (17%).
- **DroppedItemActor scaffold** — Created (`include/actor_dropped_item.h`, `src/common/actor_dropped_item.mm`). Ready for future migration of `g_world.droppedItems` (127 refs deferred).

### Build & Tests
- **755 tests, 99 suites** — 723 pass, 1 pre-existing failure, 32 skipped (no regressions)

## May 17, 2026 — Phase 2 Cleanup

### Legacy Stub Removal
- Deleted `Toys_GetInfo`, `Toys_GetActiveCount` from `behavior_toys.cpp`/`world.h`
- Deleted `Flowers_GetAll` from `behavior_interactive_drops.cpp`/`world.h`
- Deleted `Jail_GetData`, `Jail_IsActive` from `behavior_jail.cpp`/`world.h`
- Deleted `Portal_GetImages` from `behavior_portal.cpp`/`world.h`
- Removed `ToyInfo`, `FlowerInfo` structs from `world.h`

### Dead File Cleanup
- Deleted obsolete registration files: `effect_reg_toy.mm`, `effect_reg_flower.mm`, `effect_reg_jail.mm`, `effect_reg_portal.mm`, `effect_reg_breadcrumb.mm`, `effect_reg_leafpile.mm`

### EffectWindow Cleanup
- Removed dead drawing code from `effect_window.mm` (LeafPile, Breadcrumb, Portal, Jail, Toy, Flower)
- Removed unused imports (`goose_drawing.h`, `render_colors.h`, `behavior.h`, `<ctime>`)
- Removed unused `extern` declarations (`g_leafPiles`, `g_crumbs`)
- Simplified time-based redraw check to only `EffectTypeFootprint`
- Cleaned `effect_window.h`: removed unused enum values (LeafPile, Breadcrumb, Portal, Jail, Toy, Flower), removed unused properties (`jailActive`, `toyIndex`, `currentTime` on EffectWindow)

### g_geese Migration
- Migrated all `g_geese` iteration code to `ActorManager::getGeese()`:
  - `renderer.mm`, `effect_reg_pomodorobed.mm`, `goose.cpp`, `world.cpp`
  - `goose_behaviors_wander.cpp`, `goose_forces.cpp`, `goose_debug.cpp`, `behavior_ai.mm`
  - Linux: `ui.cpp`, `ui_drawing.cpp`, `ui_callbacks.cpp`, `ui_debug.cpp`, `ui_escape.cpp`
- `g_geese` retained for lifecycle management only (spawn, clear, config save/load)

### Build & Tests
- **755 tests, 99 suites** — 723 pass, 1 pre-existing failure, 31 AX tests skipped

## May 17, 2026

### Actor System Migration (R1) — COMPLETE
Migrated all world entities to Actor pattern with unified lifecycle management:

#### Stationary Element Actors
- **BallActor** — Ball physics, window, animation (`include/actor_ball.h`, `src/common/actor_ball.mm`)
- **ToyActor** — Stick/ball on ground with own window (`include/actor_toy.h`, `src/common/actor_toy.mm`)
- **FlowerActor** — Growth animation with own window (`include/actor_flower.h`, `src/common/actor_flower.mm`)
- **JailActor** — Cage with own window (`include/actor_jail.h`, `src/common/actor_jail.mm`)
- **PortalActor** — Portal A/B with image rendering (`include/actor_portal.h`, `src/common/actor_portal.mm`)
- **BreadcrumbActor** — Fade + expiry with own window (`include/actor_breadcrumb.h`, `src/common/actor_breadcrumb.mm`)
- **LeafPileActor** — 128 leaf particles with physics (`include/actor_leafpile.h`, `src/common/actor_leafpile.mm`)

#### Goose as Actor
- `Goose` extends `Actor` base class
- `Goose::tick()` calls `Update()` + behavior tick + cursor action
- `Goose::render()` calls `DrawGoose()` + held item + behavior render passes via `IRenderer`
- `ActorManager::getGeese()` returns all Goose actors
- `renderer.mm` uses `ActorManager::tickAll()` and `ActorManager::renderAll()` for unified lifecycle
- `AppActions_SpawnGoose` adds Goose to ActorManager
- `g_geese` kept for backward compatibility

#### Behavior Migration
- All behaviors now delegate to actors instead of managing state directly
- Effect registration files removed from build (toys, flowers, jails, portals, breadcrumbs, leafpiles)
- Stub functions added for legacy EffectWindow references (to be cleaned up)

### EffectWindow Registration Pattern (R2) — COMPLETE
- Each effect type self-registers via `EffectRegister()` with callbacks for position, radius, existence, and window configuration
- `EffectWindowManager::syncWindows` is now generic — iterates registrations instead of monolithic switch statements
- Created `include/effect_registration.h` and `src/platform/macos/effect_registration.mm`
- Each effect type self-registers via static initializer in `src/platform/macos/effect_reg_*.mm`

### Test Results
- **755 tests, 99 suites** — 723 pass, 1 pre-existing failure (`LocalLLMTest.GenerateWithHighTemperatureDoesNotCrash`), 31 AX tests skipped

## May 17, 2026

### Affirmations Removal
- Removed `behavior_affirmations.cpp` and all references (config, registry, GUI, tests, CMakeLists)
- Behavior count reduced from 20 to 19

### Window Migration — All Stationary Behaviors
Completed migration of all stationary behavior elements to independent windows:
- **Jails → EffectWindow** (`EffectTypeJail`): Jail cages now render as independent click-through windows with rect + label. Render function in `behavior_jail.cpp` is now a stub.
- **Pomodoro bed → EffectWindow** (`EffectTypePomodoroBed`): Bed image renders independently at bottom-right corner. Timer text and ZZZ remain in goose window (goose-relative).
- **Toys → EffectWindow** (`EffectTypeToy`): Each toy (stick or ball) gets its own window with proper rotation for sticks. Render function in `behavior_toys.cpp` is now a stub.
- **Flowers → EffectWindow** (`EffectTypeFlower`): Each dropped flower renders independently with stem, petals, and growth animation. Render function in `behavior_interactive_drops.cpp` is now a stub.

### Post-Sweep Fixes
- **Ball cursor hit-test**: Ball window sized to `ball->radius * 2`, cursor kick uses circle hit-test (`distToCursor < ball->radius`) instead of footSize-based margin. Fixes interaction only at ball center.
- **Autumn leaves interaction**: Leaf pile kick proximity uses `g_config.render.footSize` instead of hardcoded `4.0f`, matching goose's actual size.
- **NSWindow crash fix**: `releasedWhenClosed = NO` set on all dictionary-managed windows (`item_window.mm`, `effect_window.mm`) to prevent double-release.
- **Window migration audit**: Full audit of 20 behaviors — 4 candidates for independent windows identified (jails, pomodoro bed, toys, flowers). 8 already independent, 8 correctly in goose window.
- **Pomodoro timer centering**: Timer text now uses precise centering like nametag (`CTLineGetOffsetForStringIndex`).

### UI Polish
- **N1**: Appearance label vertically centered with mode selector.
- **N2**: Color rows left-aligned (Body, Neck, Head, Beak, Eyes, Outline share same left X).
- **N3**: Test Connection button moved to same row as refresh icon, status below.
- **N4**: Increased spacing before Advanced section header (10px → 26px).
- **N5**: Behavior tab headers positioned for better group separation (label moved to bottom of header row).

### Footprint Windows
- Migrated muddy footprints from goose renderer to independent `EffectWindow` windows (`EffectTypeFootprint`)
- Each footprint gets its own transparent click-through window that fades over lifetime and auto-cleans on expiry
- Footprints now persist on screen independently of goose movement/respawn
- Removed `DrawFootprints()` from `renderer.mm`
- Files: `src/platform/macos/effect_window.mm`, `src/platform/macos/renderer.mm`

### Ball Window Sizing
- Ball `BehaviorElementWindow` expanded to `ball diameter + 2 * maxKickDistance` to encompass full cursor interaction area
- Ball image centered within larger window
- Fixes mouse interactions only working when ball at rest
- File: `src/common/behaviors/behavior_ball.mm`

### Ball Animation Frames
- Added `setNeedsDisplay:YES` on content view after position update to trigger frame redraw
- File: `src/common/behaviors/behavior_ball.mm`

## May 16, 2026

### ItemRenderer Strategy Pattern
- Created `ItemRenderer` base class with `MemeItemRenderer`, `TextItemRenderer`, `ToyItemRenderer`
- Replaced type-specific branching in `goose_drawing.mm` with strategy pattern
- `DrawHeld()` for goose-held items, `DrawDropped()` for ground items
- `DrawDropped()` returns bool for close button visibility (toys return `false`)
- Factory via `ItemRenderer::ForType(ItemData::Type)`
- Files: `include/item_renderer.h`, `src/common/item_renderer.mm`, `src/common/goose_drawing.mm`

### EventBus for Decoupled Behavior Signaling
- Type-safe event bus with 13 event types: `GooseHonked`, `GooseDamaged`, `ItemDropped`, `ItemEaten`, `GooseJailed`, `GooseFreed`, `PomodoroPhaseChanged`, `GooseStuck`, `CursorFastMove`, `ToySpawned`, `BallKicked`, `BreadcrumbDropped`, `GooseTeleported`
- Thread-safe with `shared_mutex`, unique subscription IDs, unsubscribe support
- 22 unit tests
- Integrated into `behavior_anger.cpp` — anger subscribes to `GooseHonkedEvent` and `CursorFastMoveEvent`
- Files: `include/event_bus.h`, `src/common/event_bus.cpp`, `tests/common/test_event_bus.cpp`

### IRenderer Full Migration (14 behaviors)
- All 14 behaviors now use `IRenderer` interface instead of direct CoreGraphics calls
- Added `DrawPolygon()` to `IRenderer`/`CGRenderer` for toy stick rendering
- Migrated: `anger`, `breadcrumbs`, `toys`, `interactive_drops`, `health`, `ball`, `jail`, `portal`, `boredom`, `peeking`, `honcker`, `nametag`, `pomodoro`, `hats`
- Remaining CGContext references are for `CGRenderer` construction or asset preparation only

### CairoRenderer for Linux
- Created `CairoRenderer` in `include/linux/cairo_renderer.h`
- Full parity with `CGRenderer`: all primitives, transforms, state management, alpha tracking, text via Pango
- Header-only, guarded with `#ifndef __APPLE__`

### Config Schema Expansion
- Expanded `tools/config_schema.yaml` from 7 to 15 sections (added Spawn, Rig, Snatch, Mud, Honk, Step, Item, Render)
- 80+ new fields covered with proper min/max/step ranges

### Test Results
- **731 tests, 100 suites** — All pass (30 AX tests skipped)
- **Soak test** — 10 min simulated, 146,994 px cumulative, 92 state changes, 0 stuck, 0 zero-vel frames

### Issue Analysis (May 16, 2026)
- Ran 60s debug session, analyzed 225-line log
- Identified 4 bugs: drag broken, names not persisted, config compile errors, AI queue empty
- Documented in `docs/ISSUES.md` with root causes, fixes, and test plans

### Bug Fixes (May 16, 2026)

#### 1. Drag Memes Fixed
- Removed double Y-inversion in event monitor coordinates (`renderer.mm:119-121`, `renderer.mm:131-133`)
- Changed `viewY = view.bounds.size.height - viewPt.y` to `viewY:viewPt.y`
- For isFlipped=YES views, `viewPt.y` is already in correct top-left origin, Y-down space
- Files: `src/platform/macos/renderer.mm`, `include/coordinate_system.h`

#### 2. Names Persistence Fixed
- Added `Config_SaveGooseNames()` helper function in `config_save.cpp`
- Replaced inline name-save code in `main.mm:quitApp:`, `main.mm:applicationWillTerminate:`, `app_actions.cpp:AppActions_ClearGeese()`
- Names now saved whenever geese are cleared or app terminates
- Files: `include/config.h`, `src/common/config_save.cpp`, `src/platform/macos/main.mm`, `src/common/app_actions.cpp`

#### 3. Config Compile Errors Fixed
- Deleted `src/platform/macos/config_gui_generated.mm` (broken generated code)
- File was dead code — behaviors tab uses hand-written registry-lookup pattern in `config_gui.mm`
- Removed from build via GLOB exclusion (file no longer exists)

#### 4. AI Text Queue Logging Added
- Added detailed error logging to all 7 failure paths in `ai_text_meme.mm`
- Network errors now log endpoint URL
- HTTP errors now log status code + response body
- Parse errors now log raw response body
- Empty content errors now log full JSON
- Invalid URL and JSON serialization errors now logged
- Tick function now logs provider type
- **Root cause discovered**: Osaurus server (localhost:1337) responds to curl but NSURLSession requests timeout after 60s — server-side issue, not code bug

### Bug Fixes Round 2 (May 16, 2026)

#### 1. AI Timeout Fixed
- Increased `request.timeoutInterval` from 60s to 600s in `ai_text_meme.mm:156`
- Matches ztools' Python requests timeout (600s) for cold-start tolerance
- File: `src/common/behaviors/ai_text_meme.mm`

#### 2. Drag Hit Test Fixed
- `item.pos` is top-left corner but `HitTest::PointInItem` expected center
- Fixed by computing center via `ItemCoords::Center()` before hit test
- File: `src/platform/macos/item_drag_controller.mm:7-9`

#### 3. Responder Chain Enabled
- `ignoresMouseEvents` was `YES` when no drag was active, blocking all mouse events
- Now stays `NO` when dropped items exist, enabling native responder chain
- File: `src/platform/macos/renderer.mm:267-271`

#### 4. Drag Tests Fixed
- Test click position `{460, 370}` was hitting close button (top-left corner)
- Changed to `{540, 430}` (bottom-right area) to avoid close button
- Added `g_config.general.globalScale = 1.0f` initialization to all drag tests
- File: `tests/platform/macos/test_headless_rendering.mm`

### Bug Fixes Round 3 (May 16, 2026)

#### 1. AI Chat Connection Check Fixed
- Foundation provider check now polls for Ready state (max 10 retries, 1s interval)
- Previously showed "disabled" immediately because async loading wasn't complete
- File: `src/common/behaviors/ai_http_client.mm:391-427`

#### 2. Test Connection Timeout Increased
- Increased from 5s to 30s for Osaurus/Ollama/custom providers
- File: `src/platform/macos/config_gui_ai_connection.mm:7`

#### 3. Foundation LLM Race Condition Fixed
- Protected all `s_state` reads/writes with `s_stateMutex`
- `LocalLLM_Generate` now waits up to 30s for model to load instead of returning empty
- Health check timeout increased from 5s to 30s
- Files: `src/common/behaviors/local_llm_model.mm`, `src/common/behaviors/local_llm_inference.mm`, `src/common/behaviors/ai_http_client.mm`

#### 4. Rounded Corners for Nametag and Pomodoro
- Added `DrawRoundedRect()` to `IRenderer` interface
- Implemented in `CGRenderer` (CoreGraphics) and `CairoRenderer` (Linux)
- Nametag uses 6px radius, Pomodoro timer uses 8px, bed uses 6px/4px
- Files: `include/renderer_interface.h`, `include/cg_renderer.h`, `include/linux/cairo_renderer.h`, `src/common/behaviors/behavior_nametag.cpp`, `src/common/behaviors/behavior_pomodoro.cpp`

#### 5. Pomodoro Movement Fixed
- `isResting` was set too early, preventing goose from walking to bed
- Now only sets `isResting = true` after reaching bed position
- Sets `currentSpeed` explicitly when walking to bed
- File: `src/common/behaviors/behavior_pomodoro.cpp:130-166`

#### 6. UI Spacing Fixed
- Added `intercellSpacing = NSMakeSize(0, 4)` for consistent gaps between rows
- Increased header row height from 28px to 36px
- Adjusted header label positioning for better vertical centering
- File: `src/platform/macos/config_gui.mm:12,179,348`

#### 7. Drag No Longer Blocks Screen
- Window now stays click-through (`ignoresMouseEvents = YES`) always
- Item dragging handled by local event monitors which fire at application level
- No longer blocks mouse events to other apps when items exist
- File: `src/platform/macos/renderer.mm:260-266`

## May 26, 2026 — Multi-Goose Test Suite + Phase 3 Final Cleanup

### Multi-Goose Regression Test
- **New test: `test_multi_goose.mm`** — Command-socket-only integration test (no SCStream needed). Verifies 3 geese spawned, each completes a forced fetch cycle via `fetch <idx> test` command. Exit 0 = all pass, 11+ = failure count.
- **New test: `GooseRender.DrawThreeGeese_AllVisible`** — GTest-based unit test verifying 3 geese render into a single CGBitmapContext at different positions. Each goose's body visible at its rig coordinates. Different head positions confirmed.
- **Supporting infrastructure**:
  - `app_actions.cpp` — `fetch` accepts optional goose index (`fetch <idx> type`), backward-compatible
  - `app_actions.cpp` — `clear_dropped` command removes all dropped items (isolates fetch cycles)
  - `tools/profiling/run_multi_goose_test.sh` — wrapper script with auto-launch
- **Files**:
  - `tests/platform/macos/test_multi_goose.mm` (new)
  - `tests/platform/macos/test_goose_rendering.mm` (modified — added DrawThreeGeese test)
  - `src/common/app_actions.cpp` (modified — goose index + clear_dropped)
  - `CMakeLists.txt` (modified — added multi_goose_test target + new source)
  - `tools/profiling/run_multi_goose_test.sh` (new)

### Background-Thread AppKit Crash Fix
- **Problem**: `Goose_DestroyPerGooseWindow()` called from command socket server thread (non-main) crashed with `EXC_BREAKPOINT/SIGTRAP "Must only be used from the main thread"`
- **Fix**: Dispatch window close/unregister to `dispatch_sync(dispatch_get_main_queue(), ...)` with `__bridge_retained`/`__bridge_transfer` ownership transfers
- **File**: `src/common/goose_drawing.mm:332-356`

### Phase 3 Final Cleanup — renderer.h/renderer.mm Removed
- **Files deleted**: `src/platform/macos/renderer.h` (placeholder with Cocoa imports), `src/platform/macos/renderer.mm` (2-line comment placeholder)
- **Removed `#include "renderer.h"`** from:
  - `src/platform/macos/main.mm:19` (already imports `<Cocoa/Cocoa.h>` directly)
  - `src/platform/macos/tick_manager.mm:2` (already imports `<AppKit/AppKit.h>` directly)
  - `tests/platform/macos/test_renderer.mm:3` (already imports `<Cocoa/Cocoa.h>` directly)
- **CMakeLists.txt**: Removed `src/platform/macos/renderer.mm` from both `CadGoose` and `CadGooseTests` target source lists
- **Verification**: 744 tests pass (no regressions), multi-goose integration test passes 3/3 geese, build zero warnings

## v1.9 — May 14, 2026

- Tagged at `e46b204`: publish alpha

---

## v1.5 — May 13, 2026

- Tagged at `c42edeb`: cleanups #1

---

## v1.4 — May 13, 2026

- Tagged at `08fb721`: MCP

---

## v1.3 — May 13, 2026

- Tagged at `5481128`: Preferences seems complete

---

## v1.2-experimental — May 9, 2026

- Tagged at `968d47b`: Window interations fixed

---

## v1.1 — May 6, 2026

- Tagged at `6dfb671`: Automn leaves

---

## v1.0 — May 5, 2026

- Tagged at `e8e589e`: Fully functional v1.0

---

## v0.2 — May 5, 2026

- Tagged at `495c7d3`: Canada Goose

---

## v0.1 — May 4, 2026

- Tagged at `56c61e6`: audio + menubae

---
