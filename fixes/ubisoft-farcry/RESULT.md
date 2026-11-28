# RESULT: ubisoft-farcry (head 8289bf8)

Checked on the Linux laptop against 0.2.180-og.

## Compile
INCOMPLETE: apply.sh reads its patches from fixes/upstream-615-ubisoft-split/, which is NOT on this branch. Only the three wine/*.patch files are here, so the series (0001-0019, including the pool patches 0002/0004/0012 and pad 0005) could not be applied or reviewed. apply.sh and hand-merge.py were read, not run.
The three Wine patches each apply cleanly to 0.2.180's wine/ (git apply --check). Not compiled.

## Review: FAIL (incomplete), Wine part PASS WITH NOTES
- Push fixes/upstream-615-ubisoft-split/ (or put the patches in this folder) and re-queue; then CARVE_MERGE vs pool-low / POOL_CODE_KEEP_BIG and "0004 off in the Cyberpunk list" can be checked.
- apply.sh: no network use. It renames build/fex-patches/0002-... to 0028 (git mv) and edits README with sed; hand-merge.py asserts its anchors. Fine on a scratch copy.
- 0001 SLEEP_KERNEL_APC: off unless exactly "1". getenv on every non-alertable sleep (a hot path), and when on, every sleep becomes a server call instead of a host select(): slower.
- 0002 WOA_RECHECK: the 32-bit ntdll now always waits infinite waits in -10000001 slices; the unix side turns a slice back into an infinite wait when the switch is off. Side effect even when off: any caller (any process) whose timeout is exactly -10000001 (1.0000001 s) gets an infinite wait. Rare, but a unique marker would be safer.
- 0003 dxdiagn: a missing DirectShow enumerator now leaves the section empty instead of failing; logs ERR. Fine.

## Re-check (19 patches now on the branch)
Ran apply.sh (read first: local file edits only, no network) + its hand-merge.py on a scratch copy of the PC's 0.2.180 source (POOL/PAD default = applied).

## Compile: FAIL
- apply.sh exits 0, but:
  1. **wine/0002 (WOA_RECHECK) does NOT apply** (dlls/ntdll/sync.c hunk 2, unix/sync.c). 0.2.180 already has its own sliced infinite wait in RtlWaitOnAddress ("bnet-woa-recheck", env.MADEIRA_ALERT_RECHECK_MS, off by default, used by one recommended list). Same problem, second approach: drop wine/0002 or merge the "dequeued" test into the existing one. CORRECTION of my earlier result: I wrote the 3 wine patches apply (git apply --check); that was wrong (git apply inside a subfolder of a git repo silently skips the files). wine/0001 and 0003 do apply.
  2. **Two hunks are silently LOST**: `git apply --reject` overwrites a file's .rej when a later patch rejects in the same file, and hand-merge.py reads only the last one. Lost: 0006 NtTerminateProcess kill-reap hunk (process_ios.c, overwritten by 0007's .rej) and 0007's `ios_ubi_cef_patch( ptr, total_size, nt, nt_name );` call in map_image_into_view (virtual_ios.c, overwritten by 0015's). Result: kill-reap and the libcef patch never run (check-kill-reap.py and check-ubi-cef.py FAIL). Fix: hand-merge both (or move each .rej aside after each patch).
  3. **0008 Dock "skip a launcher already in the prefix" rejects its 3 core DockInstallers.swift hunks** (plan `provided`, SteamInstallScripts.mark, the `.provided` status in thirdPartyInstalls) and 1 check-dock-installers.py hunk; 0009 rejects 1 + 2 more. Only part of 0008/0009 is in: the feature is not wired. Needs a hand port against 0.2.180's DockInstallers.swift.
  4. Expected rejects (as REVIEW says): 0005 gen-config-catalog (hand-merged, ok) + docs/CONTROLLERS.md; 0011 check-game-recommendations.py (needs the merge with the other list patches); 0016 build.sh + docs (dropped on purpose); 0019 FEX README row (not added: hand-merge.py says it adds it but has no code for it).
- Swift typecheck of the whole app (after regenerating ConfigCatalog with build/tools/gen-config-catalog.py): only the old Squeeze iOS 17.5 error.
- Host tests (all 405, compared with the unpatched tree): newly broken check-game-recommendations.py (needs the list merge). New tests that FAIL: check-kill-reap, check-ubi-cef (lost hunks, above), check-woa-recheck (wine/0002), check-fex-split-lock (expects build/fex-patches/0002-ios-split-lock-atomics-inline.patch, but apply.sh renames it to 0028: rename the test too), check-wine-patches (expects the 0016 build.sh hunk that is dropped: drop or fix the test), check-pool-carve-merge and check-pool-code-policy (their fixtures copy functions from virtual_ios.c but not ios_pool_low_carve_max, which 0.2.180's code calls: test/tree mismatch). check-not-bcd and check-pad-log are report tools (exit 1 when they find nothing). Pass after the catalog regeneration: check-self-write, check-sleep-kernel-apc, check-x64-hook-zone, check-config-catalog.

## Review: FAIL (as a series on 0.2.180)
Not shippable as apply.sh stands: fix items 1-3 first. The individual changes I read look sound (see REVIEW.md for the per-patch notes); the pool items still wait on the Memory pool thread.

## Note (laptop, later)
In the re-check above I regenerated ConfigCatalog.generated.swift with build/tools/gen-config-catalog.py ON LINUX. That writes only 395 of 1199 entries, so the host-test lines marked "pass after the catalog regeneration" are not reliable. The FAILS stand (they come from the lost hunks, wine/0002 and the tests' own expectations). Regenerate the catalog on the Mac.
