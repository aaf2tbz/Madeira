# BUILD BRIEF: 0.2.183, from the laptop (Nov 30)

This is a delta on 0.2.182: one script, 37 steps, built the same way as 182.

The laptop tested it on its own 0.2.182 tree (0.2.181 + apply-delta-0.2.182.sh, 7 steps). On a fresh copy the script exits 0 with 37 ok and 0 skipped, and the result matches the tree that was compiled and reviewed step by step.

## 0. Get it
`git fetch origin fix/build-0.2.183 && git worktree add ../build-0.2.183 origin/fix/build-0.2.183`

## 1. Apply (on a copy of the 0.2.182 source you built 182 from)
`./apply-delta-0.2.183.sh "<0.2.182 source root>"`

Same rules as 181/182:
- --fuzz=0.
- A step that already reverse-applies is SKIPPED and logged.
- Anything else that does not apply exactly stops the script.

It then sets MARKETING_VERSION = 0.2.183 and CURRENT_PROJECT_VERSION = 183. The order and off switches are in build-0.2.183/steps.tsv.

Steps 01-26 are the items. Steps 27-34 are the laptop's fixes from its own reviews, so 183 has no known must-fix item:

| # | step | what it fixes |
|---|---|---|
| 27 | upstream643 inner patch into wine/ | 641/643's Wine changes now really ship: both patches/wine-*-response-summary.patch are applied into wine/dlls/{winhttp/request.c, wininet/http.c}. Nothing in the build applied patches/. |
| 28 | upstream642 newest-first; mem-split + big-map via MadeiraConfig.flag | 642: a slow buffer named with an older buffer's counts (pointer reuse). The mem-split/big-map off switches now work from madeira.cfg. |
| 29 | cyberpunk-strip-nocopy | Tab/CRLF NOCOPY lines are matched. No false "could not rewrite" when a comment names the key. |
| 30 | gethelp-remove-lines | A remove-only Apply is `.removed(n)`: "Removed n line(s)", with no Undo. Undo used to restore nothing, or an older record. |
| 31 | hang-dump-code-bytes | No `code=` for a 32-bit guest pc (it read host bytes at the guest address). |
| 32 | external-launch-async | The @Published writes (folders, mounted, notePending) and publishOpened now run on main (DispatchQueue.main.sync off main). No deadlock found. |
| 33 | drg-dx11-recommended | The DRG list ends with the standard "tested defaults" block, like every list (the game-list test requires it). |
| 34 | game-list test | Registers DRG (ids, counts 81/110) and stubs GetHelpCore.autoTuneHeaderPrefix, which auto-lines-record made the test fixture need. |
| 35 | **auto-fix** (added Nov 30, Cameron's OK) | Fix this game button, auto-tune ON by default, a rule is offered after the same failure twice, Worked ratings share config lines. |
| 36 | auto-fix review fixes | (1) The shared lines are filtered on the device: only catalogued switch/number/fixed-choice keys with a value of that kind (no args, paths or other text); then PrivacyScrub. (2) jit-pool-auto's lines are judged only by a run in a later app process than the one that wrote them (the pool is sized once per app run; the open-run marker now records the run's process). (3) Once those lines were tried and taken out, JITPoolAuto does not add them back, so no extra failed start. |
| 37 | **jit-alias-release off by default** (STP SIGBUS) | 181's PLA-205 retired a Mono JIT page's write alias, so `stp q16,q17,[x11],#32` looped on "Unhandled JIT SIGBUS" (Planet Crafter, Cult of the Lamb, Silksong). Planet Crafter A/B on 182: 290 SIGBUS on, 0 off. Off = 180 behaviour. Back on: env.MADEIRA_JIT_ALIAS_RELEASE = 1. The real fix will follow once the log shows how the freed VA comes back. |

## In 183 (27 items)
| # | item | kind | rebuild |
|---|---|---|---|
| 01 | dual-network-log (v2) | log | app |
| 02 | big-picture-64bit (+ test pin v7) | list | app |
| 03 | lego-bp-wow-window (Big Picture v8 + MADEIRA_WOW_PLACEHOLDER_KEEP) | fix | ntdll-unix, app |
| 04 | re9-pool-low-margin (+ test pin v3) | list | app |
| 05 | beamng-force-dx11 (+ test-2) | list | app |
| 06 | external-launch-async | fix | app |
| 07 | mem-split | log | app |
| 08 | auto-lines-record | fix | app |
| 09 | cyberpunk-strip-nocopy | fix | app |
| 10 | gethelp-remove-lines | feature | app |
| 11 | drg-dx11-recommended | list | app |
| 12 | big-map | log | app |
| 13 | dinput-auto-sticky | fix | Wine PE dinput |
| 14 | hang-dump-code-bytes | log | ntdll-unix (server_ios.c) |
| 15 | steam-cloud-pattern-siblings | fix | app |
| 16 | wine-reloc-imagebase | fix | Wine PE ntdll (loader.c) |
| 17 | bo3-needle-scan (opt-in) | log | ntdll unix (wine/dlls/ntdll/unix/file.c) |
| 18 | vmeta-load-fence (opt-in; 181 rebase) | fix | FEX ARM64EC + WOW64 |
| 19 | dbgcore-optin (opt-in) | new dll | Wine configure + build-modules (dbgcore-optin.dll), app |
| 20 | upstream638 | test | - |
| 21 | upstream639 pool-img-top | log | ntdll-unix (virtual_ios.c) |
| 22 | upstream640 replay-split-spread | log | madeira-d3d12 |
| 23 | upstream641 winhttp status log | log | Wine PE winhttp |
| 24 | upstream642 slow cmdbuf log | log | madeira-d3d12 |
| 25 | upstream643 wininet status log | log | Wine PE wininet |
| 26 | upstream-dxmt58 pso-archive-prompt | fix | DXMT winemetal (unix) |
| 35 | auto-fix (+ fixes in 36) | feature | app |
| 37 | jit-alias-release default off | fix | ntdll-unix (virtual_ios.c) |

## Not in 183 (say if you want any added)
- **upstream636-fps-stall**: needs fps-overlay-vulkan-presents first, otherwise every Vulkan game shows STALL.
- **pool-pair-below** (+ native-182): a whole-build item (FEX + ntdll). The last 3 native fixes have not had their own review. Add it as its own step if wanted.
- **menu-button-log** and **ffxv-compile-restart**: no patch yet.
- **planet-crafter-stack-ovf**: parked (cancelled 01:12Z).
- **wine-linux**: parked.
- **steam-layout-import-full**: already in 181.

## 2. ConfigCatalog (PC/Mac, not Linux)
Run `python3 build/tools/gen-config-catalog.py`, then check these new keys are in it:
- env.MADEIRA_DUAL_NETWORK_LOG
- env.MADEIRA_WOW_PLACEHOLDER_KEEP
- env.MADEIRA_EXTERNAL_LAUNCH_ASYNC
- env.MADEIRA_MEM_SPLIT
- env.MADEIRA_JIT_POOL_AUTO_RECORD
- env.MADEIRA_STRIP_LAUNCHER_NOCOPY
- env.MADEIRA_GET_HELP_REMOVE
- env.MADEIRA_BIG_MAP
- env.MADEIRA_TS_CODE_BYTES
- env.MADEIRA_CLOUD_PATTERN_FIX
- env.MADEIRA_RELOC_IMAGEBASE
- env.MADEIRA_NEEDLE_SCAN (bool, default 0)
- env.MADEIRA_EC_VMETA_LOAD_FENCE
- madeira.cfg dbgcore and env.MADEIRA_DBGCORE
- env.MADEIRA_POOL_IMG_TOP
- env.MADEIRA_HTTP_LOG
- env.MADEIRA_PSO_ARCHIVE_PROMPT
- env.MADEIRA_AUTO_TUNE: default now **1** (off switch for all of auto-fix)
- env.MADEIRA_JIT_ALIAS_RELEASE (bool, default 0)
- env.MADEIRA_AUTO_FIX_TWICE, env.MADEIRA_AUTO_FIX_BUTTON, env.MADEIRA_AUTO_FIX_LEARN (bool, default 1)

The items' own ConfigCatalog.generated.swift hunks were left out (the laptop's catalog is not the regenerated one), so the regen covers them.

## 3. Native rebuilds
- **ntdll-unix**:
  - virtual_ios.c (lego, upstream639, step 37)
  - server_ios.c (hang-dump)
  - wine/dlls/ntdll/unix/file.c (bo3-needle-scan)
- **Wine PE** (every arch it ships for):
  - ntdll (loader.c: wine-reloc)
  - dinput (joystick_ios.c)
  - winhttp, wininet
- **Wine configure is changed** (dbgcore): re-run configure, which build-modules.sh does once by itself now. Then `build/wine-pe/build-modules.sh dbgcore` and commit app/Madeira/arm64ec-windows/dbgcore-optin.dll.
- **FEX ARM64EC + WOW64**: vmeta-load-fence (Core.cpp, OpcodeDispatcher.h, ARM64EC Module.cpp).
- **DXMT**: winemetal_unix.c (dxmt58).
- **madeira-d3d12 PE**: upstream640 and 642.
- **App** (Swift): steps 01-12, 15, 19, 35 and the fixes.
- No Mesa, DXVK or vkd3d-proton changes.

## Checked on the laptop
- **Apply**: the full script on a fresh 182 copy, 37 ok.
- **Swift**: whole-app typecheck of the final tree, 0 new errors (only Squeeze).
- **Host tests**: check-game-recommendations, check-cbmeta-table, check-replay-split, check-reset-latency, check-http-summary, check-wininet-summary, check-pso-archive and check-d3d12-perf-window all PASS on the final tree.
- **Per-step compiles** (done when each was reviewed): ntdll-unix files (iOS clang syntax compile with a stand-in config.h, the same warnings before and after), Wine PE files (llvm-mingw syntax compile), FEX ARM64EC (vmeta: full link), DXMT winemetal (no new warnings), madeira-d3d12 (only the 3 old warnings).
- **Segment growth**: no step adds a large static array. upstream639 adds about 650 B and upstream642 about 1.5 KB.

## NOT checked
- App build / Metal step and device runs.
- Linking dbgcore (it needs the configured Wine tree).
- The whole host-test suite: an earlier run was stopped for low memory.
- auto-fix's server part (fixes/auto-fix/server/, the Get Help worker) deploys separately. Open there: the id check is spoofable (the app key ships in the app) and vouchLines stores the raw ip.

## Reviews
Every item had an independent second look. The results are in each fixes/<name>/RESULT.md on its branch or on fix/laptop-chat. Steps 27-34 were reviewed together by a separate reviewer: all PASS, with notes on 30 (new label not localised), 32 (some off-main reads and refreshSteam/externalStorageReconnected still race, left as before) and 27 (fine).
