# BUILD BRIEF: 0.2.184 prep, from the laptop (Nov 30)

This is a small delta on 0.2.183: one script, 7 steps (02-08; 01 was dropped Dec 1). It has the PC's 18:10Z follow-ups, the STP SIGBUS log fix (step 05), pool-pair-below (Cameron: "do it for the next build") pool-b-hold (step 06, from the memory pool thread) game-page-fix (step 07, from the auto-fix thread) and steam-sdl3-x64 (step 08, Controllers thread). It is not a full 184 yet; more items can be added.

## 0. Get it
`git fetch origin fix/build-0.2.184 && git worktree add ../build-0.2.184 origin/fix/build-0.2.184`

## 1. Apply (on a copy of the 0.2.183 source you built 183 from)
`./apply-delta-0.2.184.sh "<0.2.183 source root>"`
- Same rules as before: --fuzz=0, a step that is already in is SKIPPED, and anything else that does not apply stops the script.
- It sets MARKETING_VERSION = 0.2.184 and CURRENT_PROJECT_VERSION = 184.

| # | step | what | off |
|---|---|---|---|
| ~~01~~ | dropped | jit-alias-release stays ON (as in your 36-step 183). Your 23:25Z correction: the switch did not stop the STP lines, so it is not the cause. If your 183 source has step 37, revert it, or keep it: it is harmless either way. | - |
| 02 | texts + 2 tests | The 9 auto-fix / gethelp-remove texts in six languages (ko/ru/zh use positional %1$d/%2$@). check-get-help: the "did it work?" question follows any Apply that changed the config (lines added or removed), as 183's gethelp-remove-lines intends. check-jit-pool-notice-now: allows auto-fix's startTrial line. | - |
| 03 | catalog | gen-config-catalog.py: env.MADEIRA_RELOC_IMAGEBASE is listed (bool, default 1; it is read through RtlInitUnicodeString, which the scan does not match). env.MADEIRA_NEEDLE_SCAN has default 0. | - |
| 04 | **pool-pair-below** (WHOLE-BUILD: ntdll-unix + FEX) | Opt-in for RE Requiem's split pool: region A below the exe window, B above, the window in WINE_IOS_JIT_HOLE. Includes the Swift patch, the catalog entry, pool-pair-below-native-182 (ios_jit_rx_in_pool at every alias/write site) plus one more site (the SIGBUS exec-fault check, so an exe page in the hole is not called "JIT .data"), and a new FEX stack patch build/fex-patches/0031-fexcore-pool-hole-alias.patch (FEX Arm64.cpp; it numbers after your 0030). Default: with no hole the native test is exactly the old one. Note: pool-split is on by default and sets a hole for the main stack, so faults there no longer go to the PROT_NONE alias for any game; the reviewers called that a fix. | default OFF; pool-pair-below = 1 turns it on |
| 05 | **smc-simd store pairs** (FEX ARM64EC) | ml-erE389 also takes SIMD store pairs (STP/STNP S/D/Q). Unity Mono's `stp q16,q17,[x11],#32` (0xAC814570) into a fresh JIT page was handled by the SMC path and retried, but FEXCore printed "Unhandled JIT SIGBUS" for it. It is now logged as `[smc-simd] ... form=stp-simd`. Same result as before (claimed, Pc unchanged). New FEX stack patch 0032-windows-ios-smc-simd-store-pair.patch, written on top of your 0030 (vmeta, also in Module.cpp). | env.MADEIRA_FEX_SMC_SIMD_DECLINE = 0 |
| 06 | **pool-b-hold** (app only) | From the memory pool thread (Halo MCC sign-in, small pool). At app start, the image-load constructor reserves (PROT_NONE, no memory) the free run above the main thread's stack, below 0x180000000, where pool-split's region B goes; StikJITHelper releases it right after the first placeholder, before the pool request. Laptop change after the second review: the original took only the first region above the placeholder, which on a real stack (guard page + stack + strings) falls inside the stack, so it would hold nothing, silently. It now walks up to 8 regions and logs `[pool-b-hold] rev=pool-b-hold-2 released 0x...+NMB`, or why nothing was held. Catalog entry added. Host test tests/host/check-pool-b-hold.py. pool-first is NOT in (parked; never ship both). | default OFF; madeira.cfg `pool-b-hold = 1` turns it on (madeira.cfg only: read before main) |
| 07 | **game-page-fix** (app only) | From the auto-fix thread (Cameron's go: mock-ups B and C). B: "Fix this game" and "Reset to Recommended" right under Play on the game page (both layouts), same actions as Advanced (which keeps its copies). C: the "<game> Stopped" box gets "Fix this game" and a first sentence when auto-tune has a fix waiting. Rebased on 183 (the old pending-prs/auto-fix was NOT applied again; 183 has auto-fix). Laptop changes after the review: the box shows again once auto-tune's log scan has finished (it was set up before the scan, so the button mostly never showed); a fix from the box reloads an open game page's config; B on the pad respects the new Reset question; Fix follows the same switches as Advanced (GetHelp, auto-tune, MADEIRA_AUTO_FIX_BUTTON); Reset shows for every entry as in Advanced; "Get Help (below)". 2 new texts translated (6 languages). Catalog: 2 entries in gen-config-catalog.py (the diff's hand edit of ConfigCatalog.generated.swift was dropped). | env.MADEIRA_GAME_PAGE_FIX = 0; env.MADEIRA_STOPPED_FIX = 0 (both default on) |
| 08 | **steam-sdl3-x64** (a DLL; no code change) | Adds build/sdl3/build.sh (Vugar/Vuqar05's fork, commit bfb0e07), the THIRD-PARTY-NOTICES row (SDL 3, zlib, unmodified) and the .gitignore lines. **You must run `build/sdl3/build.sh` before the app build** (LLVM_MINGW=<your llvm-mingw bin> if not the default path; it needs network for the SDL clone, plus cmake and ninja). It builds upstream SDL at b1362f8a4 (release-3.4.0-98; the script checks the commit) as an x86-64 SDL3.dll into app/Madeira/arm64ec-windows/, with sdl3-notices.txt. The farm links it into C:\windows\system32 every session, so steamclient64.dll in Dock finds it ("Couldn't load SDL3.dll" goes away). Laptop change: it links with --no-insert-timestamp. The laptop's Linux build (llvm-mingw 20260421) is 2,993,152 bytes, sha256 bb0520af49b08429976e1e2437eea4efbac3dc2f8ac582750e784cf16329cc44, the same on two clean builds; compare yours. Device test: row 61. | do not run build.sh, or delete arm64ec-windows/SDL3.dll; nothing changes unless the pad is in HID mode (env.MADEIRA_PAD_MODE = hid) |

## 2. ConfigCatalog (PC/Mac)
Run `python3 build/tools/gen-config-catalog.py`. Then check that it lists env.MADEIRA_RELOC_IMAGEBASE (default 1), env.MADEIRA_NEEDLE_SCAN (default 0) pool-pair-below and pool-b-hold (both bool, default 0, Memory & JIT pool), env.MADEIRA_GAME_PAGE_FIX and env.MADEIRA_STOPPED_FIX (bool, default 1, App & front end).

## 3. Rebuilds
- ntdll-unix: virtual_ios.c (04), signal_arm64_ios.c and server_ios.c (04).
- FEX ARM64EC + WOW64 (04, 05; apply.sh sees 0031 and 0032 as applied).
- App: the string catalog (07: 2 texts), StikJITHelper.swift (04, 06), JITAllocator.c/.h (06), Library.swift, GetHelpView.swift, AutoTune.swift (07).
- SDL3.dll (08): run build/sdl3/build.sh before packaging.
- No Wine PE, DXMT, Mesa or d3d12 changes.

## Your item 3 (FEX stack patch 0030)
- The laptop's 183 had no build/fex-patches file for step 18 (vmeta-load-fence): it changed FEX/ directly.
- Keep your 0030. The laptop's own version (FEX-relative paths, built from the step 18 commit) reverse-applies cleanly on the 183 tree; compare it with yours if you like.
- It is not added here, so it can't clash with yours. Please commit yours into the source so 184 starts from it.

## Checked on the laptop
- Apply: on a 183 built from 36 steps (yours), 02-05 are ok.
- check-get-help and check-jit-pool-notice-now: PASS.
- check-translations: the same 3 failures as before (stale keys, 'Pair on this %@', 3 pre-existing missing texts), none new.
- The full script on a fresh 36-step 183: 02-05 ok; the result equals the reviewed tree apart from the version lines.
- Swift whole-app typecheck with 04: 0 new errors (only Squeeze).
- Step 04: check-pool-pair-below.py and check-pool-pair-below-native.py PASS. ntdll-unix virtual_ios/signal_arm64_ios/server_ios: iOS clang syntax compile, 0 errors, warnings identical to 183. 0031 reverse-applies on top of 0029 (scratch repo check).
- Step 05: mask checked on stp q (post), stp d, stnp q = match; ldp q, integer stp x, str q = no match. FEX ARM64EC links with it, 0 new warnings. 0032 reverse-applies on the tree.
- FEX ARM64EC (libarm64ecfex.dll) and WOW64 (libwow64fex.dll) both link with 04 + 05.
- Step 04 reviews: the laptop's 01:57Z FAIL led to the native patch; round 1 and round 2 reviews on it; the last three fixes (ml1276/ml1283 split-store emulators, SIGBUS repair gate) had their own independent review today: all PASS WITH NOTES. Notes: a store that crosses from a pool page into a writable exe page is refused, not emulated (before, it hit PROT_NONE); ios_emulate_store has an old page-crossing gap at the hole edge (unlikely). Not device-tested: start with re9, pool-pair-below = 1; success = no SHRINKING/EXHAUSTED, steamclient64.dll loads, the game gets past its window.

- Step 06: applies with --fuzz=0 on the 36-step and the 37-step 183 (the full script: 02-06 ok on both). iOS clang compile of JITAllocator.c: 0 errors, the same 4 warnings as before; static data +20 B (two unsigned long + one unsigned, no arrays); no startup vm_deallocate (the release is at the pool request). check-pool-b-hold.py PASS 6/6 (compiles the real constructor against a mock VM map: Halo layout, a 3-region stack crossing the 16MB boundary, small mapping above the stack, high stack, early-pool-above, off). Swift typecheck with 06 (-2): 0 new errors (only Squeeze). Reviews: first independent review FAIL (the silent no-hold above); fixed; second review PASS WITH NOTES. Pre-existing, not from 06: check-pool-split.py fails at `jit_pool_offset = cand + alloc_size` on 183 too.
- Step 06 retest (iPad, pool-b-hold = 1 in madeira.cfg, 3+ launches each: Halo MCC press Sign in, BO3, Terraria, Stardew): every launch logs `[pool-b-hold] ... released`, `[pool-split] ... pair placed` with region B >= 200 MB, no 223/249 MB block in 0x16f000000-0x180000000 at `[big-map] before pool request`, 0 EXHAUSTED, Halo sign-in draws. Watch for: the 223 MB mapping failing instead of moving.

- Step 07: the full script 02-07 ok on the 36-step and 37-step 183. Host tests PASS: check-game-page-fix.py (new), check-game-recommendations.py and check-get-help.py (both updated for the new B-button guard), check-library-*. check-translations: only the same 2 old failures, none new. Swift typecheck with 06 + 07: 0 new errors (only Squeeze). Reviews: first independent review FAIL (the Stopped box race, stale config, B button, wording, switches); fixed; re-review PASS WITH NOTES; its should-fix (no re-show if another game started in the 0.4 s gap) is fixed too. Not device-tested: check that the Stopped box comes back with Fix this game after the second identical crash (log `[stopped-fix] ... the Stopped box shows again`), and that iOS shows the alert again after 0.4 s.

- Step 08: the full script 02-08 ok on both 183 trees (build.sh is created executable). build.sh built twice from clean on the laptop: byte-identical DLL (sha above), PE32+ x86-64. Fresh review: PASS WITH NOTES (below, and in fix/steam-sdl3-x64 RESULT.md).

## STP SIGBUS: what the NOswitch log shows
- There is not one `[jit-alias] PLA-205 release` line in it. The release logs each of its first 32 retirements, so it retired nothing in that run. With nothing retired, the switch changes no behaviour. The 290 vs 0 A/B was most likely chance (n = 1 each).
- All 20 `smc #N declined` lines in the extract are at a different address, one per fresh Mono JIT chunk (706AB9..., 706BB7..., 706DD3..., 7073644810, ...). The store landed on the retry and the copy loop went on. It is log noise of the same kind ml-erE389 fixed for STR Q (tModLoader), not a hang. Step 05 fixes the label.
- Step 01 is dropped: your 23:25Z correction confirms the switch-on run has the same 309 lines.
- Open: if the game really stopped in the NOswitch run, the cause is elsewhere. Please say what the player saw (crash, freeze, or still playing) and send the last 100 lines of that log.
