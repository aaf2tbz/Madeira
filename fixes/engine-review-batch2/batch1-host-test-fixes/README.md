# batch1-host-test-fixes

Follow-up to batch 1 of the engine-review fixes (Nov 28 2026). Six tests in tests/host fail on pristine 0.2.180 plus the 12
batch-1 patches and pass on pristine. I found the culprit by bisecting: I swapped in virtual_ios.c after each patch, one at a time, and ran the six tests
on pristine tests/host. **Verdict: all six are test updates. No real patch bug was found.**

Apply: pristine 0.2.180, then the 12 patches in README order, then `patch -p1 < batch1-host-test-fixes.patch`.

| # | Test | First failing patch | Cause | Fix (file:line after the fix) |
|---|------|---------------------|-------|-------------------------------|
| 1 | check-pool-placement | pool-grace-no-sleep-locked | The fixture extracts ios_pool_alloc_range_ex, which now calls ios_pool_grace_steps (virtual_ios.c:3056) and reads the TLS ios_pool_under_vmutex (:3054). Neither is in the fixture, so the build fails with an implicit declaration under -Werror. | Extract both through one helper signature `static __thread int ios_pool_under_vmutex;` (the slice runs to the end of ios_pool_grace_steps). tests/host/check-pool-placement.py:40 |
| 2 | check-monitor-cadence | diag-quiet-defaults | ios_warmer_sweep_cycles now calls ios_lean_diag_virtual (virtual_ios.c:1106), and the fixture lacks it. In the real file it is defined earlier, at :1061. | Extract ios_lean_diag_virtual and stub `ios_last_footprint_mb` = 0 (below 2400 MB, so the expected 30/5/60 cycles stay the same). check-monitor-cadence.py:30, :48 |
| 3 | check-pool-low-images | pool-grace-no-sleep-locked | (a) It asserts the exact image-allocation text, and the patch renamed the calls to ios_pool_alloc_range_vm(..) /* ml-er5 */. (b) The fixture compiles that text, so it also needs ios_pool_alloc_range_vm (:3695) and the grace helper. | Match the new text, and add `ios_pool_under_vmutex`+grace_steps and `ios_pool_alloc_range_vm` to the helpers. check-pool-low-images.py:32, :35, :47, :50 |
| 4 | check-pool-tail-for-head | pool-grace-no-sleep-locked | It searches for `ios_pool_alloc_range(alloc_size, ...)` (anon RWX) and `..._tagged` (image), which the patch replaced with `ios_pool_alloc_range_vm`. | Search for the new names, with the same counts (2 and 2). check-pool-tail-for-head.py:66, :68, :70, :72 |
| 5 | check-image-reload | pool-grace-no-sleep-locked | `alloc.index('offset = ios_pool_alloc_range_tagged(')`: the call was renamed. | `ios_pool_alloc_range_vm(`. check-image-reload.py:76 |
| 6 | check-jit-mappings-2048 | pool-grace-no-sleep-locked | It requires the image `..._tagged(` call after the has_room refusal: the call was renamed. | `ios_pool_alloc_range_vm(`. check-jit-mappings-2048.py:70 |

Bisect results (exit code for each of the 6 tests in table order, virtual_ios.c after patch N):
v01-v04: 0 0 0 0 0 0; v05 diag-quiet-defaults: 0 1 0 0 0 0; v06 pool-grace-no-sleep-locked onward: 1 1 1 1 1 1.

Why these are not patch bugs: the real file declares every function before its first use, since ios_lean_diag_virtual (:1061) comes
before ios_warmer_sweep_cycles (:1096) and ios_pool_grace_steps (:3056) comes before ios_pool_alloc_range_ex. The renamed calls
pass the same size and limit, plus tag 0 (anon) or image_tag (image), and ios_pool_alloc_range_vm only brackets
ios_pool_alloc_range_tagged with the TLS flag. The flag only shortens the wait. The grace check itself is unchanged.

## Full tests/host rerun (python3 -I, 300 s timeout each, Linux container cc)
Pristine: 392 scripts, all exit 0. Pristine + 12 + this fix: 393 scripts, all exit 0. The only difference is the new
check-d3d9-texmem.py (added by d3d9-texmem-full), which exits 0. Results: res-pristine.txt, res-full.txt in this folder.
This is a host-test result only. It is not an iOS compile or a game run.
