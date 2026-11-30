# BUILD BRIEF: 0.2.184 prep, from the laptop (Nov 30)

This is a small delta on 0.2.183: one script, 5 steps. It has the PC's 18:10Z follow-ups, the STP SIGBUS stop-gap and pool-pair-below (Cameron: "do it for the next build"). It is not a full 184 yet; more items can be added.

## 0. Get it
`git fetch origin fix/build-0.2.184 && git worktree add ../build-0.2.184 origin/fix/build-0.2.184`

## 1. Apply (on a copy of the 0.2.183 source you built 183 from)
`./apply-delta-0.2.184.sh "<0.2.183 source root>"`
- Same rules as before: --fuzz=0, a step that is already in is SKIPPED, and anything else that does not apply stops the script.
- It sets MARKETING_VERSION = 0.2.184 and CURRENT_PROJECT_VERSION = 184.

| # | step | what | off |
|---|---|---|---|
| 01 | jit-alias-release default off | 183's step 37 (fix/build-0.2.183 @ cfc9ebe1). Your 183 IPA was built from 36 steps, so it does not have it. Unity Mono games (Planet Crafter, Cult of the Lamb, Silksong) loop on "Unhandled JIT SIGBUS" stp q16,q17,[x11],#32 when PLA-205 retires a JIT page's alias. A/B on 182: 290 vs 0. SKIPPED if your tree has it. | env.MADEIRA_JIT_ALIAS_RELEASE = 1 |
| 02 | texts + 2 tests | The 9 auto-fix / gethelp-remove texts in six languages (ko/ru/zh use positional %1$d/%2$@). check-get-help: the "did it work?" question follows any Apply that changed the config (lines added or removed), as 183's gethelp-remove-lines intends. check-jit-pool-notice-now: allows auto-fix's startTrial line. | - |
| 03 | catalog | gen-config-catalog.py: env.MADEIRA_RELOC_IMAGEBASE is listed (bool, default 1; it is read through RtlInitUnicodeString, which the scan does not match). env.MADEIRA_NEEDLE_SCAN has default 0. | - |
| 04 | **pool-pair-below** (WHOLE-BUILD: ntdll-unix + FEX) | Opt-in for RE Requiem's split pool: region A below the exe window, B above, the window in WINE_IOS_JIT_HOLE. Includes the Swift patch, the catalog entry, pool-pair-below-native-182 (ios_jit_rx_in_pool at every alias/write site) plus one more site (the SIGBUS exec-fault check, so an exe page in the hole is not called "JIT .data"), and a new FEX stack patch build/fex-patches/0031-fexcore-pool-hole-alias.patch (FEX Arm64.cpp; it numbers after your 0030). Default: with no hole the native test is exactly the old one. Note: pool-split is on by default and sets a hole for the main stack, so faults there no longer go to the PROT_NONE alias for any game; the reviewers called that a fix. | default OFF; pool-pair-below = 1 turns it on |
| 05 | **smc-simd store pairs** (FEX ARM64EC) | ml-erE389 also takes SIMD store pairs (STP/STNP S/D/Q). Unity Mono's `stp q16,q17,[x11],#32` (0xAC814570) into a fresh JIT page was handled by the SMC path and retried, but FEXCore printed "Unhandled JIT SIGBUS" for it. It is now logged as `[smc-simd] ... form=stp-simd`. Same result as before (claimed, Pc unchanged). New FEX stack patch 0032-windows-ios-smc-simd-store-pair.patch, written on top of your 0030 (vmeta, also in Module.cpp). | env.MADEIRA_FEX_SMC_SIMD_DECLINE = 0 |

## 2. ConfigCatalog (PC/Mac)
Run `python3 build/tools/gen-config-catalog.py`. Then check that it lists env.MADEIRA_RELOC_IMAGEBASE (default 1), env.MADEIRA_NEEDLE_SCAN (default 0), env.MADEIRA_JIT_ALIAS_RELEASE (default 0) and pool-pair-below (bool, default 0, Memory & JIT pool).

## 3. Rebuilds
- ntdll-unix: virtual_ios.c (01, 04), signal_arm64_ios.c and server_ios.c (04).
- FEX ARM64EC + WOW64 (04, 05; apply.sh sees 0031 and 0032 as applied).
- App: the string catalog, StikJITHelper.swift (04).
- No Wine PE, DXMT, Mesa or d3d12 changes.

## Your item 3 (FEX stack patch 0030)
- The laptop's 183 had no build/fex-patches file for step 18 (vmeta-load-fence): it changed FEX/ directly.
- Keep your 0030. The laptop's own version (FEX-relative paths, built from the step 18 commit) reverse-applies cleanly on the 183 tree; compare it with yours if you like.
- It is not added here, so it can't clash with yours. Please commit yours into the source so 184 starts from it.

## Checked on the laptop
- Apply: on a 183 that has step 37, 01 is SKIPPED and 02-03 are ok. On a 183 built from 36 steps, all 3 are ok.
- check-get-help and check-jit-pool-notice-now: PASS.
- check-translations: the same 3 failures as before (stale keys, 'Pair on this %@', 3 pre-existing missing texts), none new.
- virtual_ios.c (step 01): iOS clang compiles it with the same warnings as before.
- Step 04: the full script on a fresh 183 copy: 01 SKIPPED, 02-04 ok; the result equals the reviewed tree apart from the version lines.
- Swift whole-app typecheck with 04: 0 new errors (only Squeeze).
- Step 04: check-pool-pair-below.py and check-pool-pair-below-native.py PASS. ntdll-unix virtual_ios/signal_arm64_ios/server_ios: iOS clang syntax compile, 0 errors, warnings identical to 183. 0031 reverse-applies on top of 0029 (scratch repo check).
- Step 05: mask checked on stp q (post), stp d, stnp q = match; ldp q, integer stp x, str q = no match. FEX ARM64EC links with it, 0 new warnings. 0032 reverse-applies on the tree.
- FEX ARM64EC (libarm64ecfex.dll) and WOW64 (libwow64fex.dll) both link with 04 + 05.
- Step 04 reviews: the laptop's 01:57Z FAIL led to the native patch; round 1 and round 2 reviews on it; the last three fixes (ml1276/ml1283 split-store emulators, SIGBUS repair gate) had their own independent review today: all PASS WITH NOTES. Notes: a store that crosses from a pool page into a writable exe page is refused, not emulated (before, it hit PROT_NONE); ios_emulate_store has an old page-crossing gap at the hole edge (unlikely). Not device-tested: start with re9, pool-pair-below = 1; success = no SHRINKING/EXHAUSTED, steamclient64.dll loads, the game gets past its window.

## STP SIGBUS: what the NOswitch log shows
- There is not one `[jit-alias] PLA-205 release` line in it. The release logs each of its first 32 retirements, so it retired nothing in that run. With nothing retired, the switch changes no behaviour. The 290 vs 0 A/B was most likely chance (n = 1 each).
- All 20 `smc #N declined` lines in the extract are at a different address, one per fresh Mono JIT chunk (706AB9..., 706BB7..., 706DD3..., 7073644810, ...). The store landed on the retry and the copy loop went on. It is log noise of the same kind ml-erE389 fixed for STR Q (tModLoader), not a hang. Step 05 fixes the label.
- Step 01 (jit-alias-release off) is kept for now. It is harmless (= 180), but it is not the fix. PLA-205 fixes a real stale-alias bug, so it should go back on in a later build once a game run confirms nothing else changes.
- Open: if the game really stopped in the NOswitch run, the cause is elsewhere. Please say what the player saw (crash, freeze, or still playing) and send the last 100 lines of that log.
