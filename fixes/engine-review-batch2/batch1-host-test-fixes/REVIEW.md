# batch1-host-test-fixes: review

Laptop compile: pending
Second review: pending

Scope: test-only (tests/host/*.py, 6 files). No C, Swift or JS change. Applies with `patch -p1` on top of the 12 batch-1 patches
(order in pending-prs/engine-review-fixes-2026-11-28/README.md, "Batch 1 written").

For the reviewer:
- None of the six failures is a bug in a batch-1 patch: in all six, the test copies production code into a fixture or matches exact source text.
- pool-grace-no-sleep-locked: confirm every ios_pool_alloc_range_vm call site holds virtual_mutex. The 5 sites are in
  mprotect_exec, reached through mprotect_range/set_vprot and map_image_into_view (virtual_map_image takes virtual_mutex at
  virtual_ios.c:29179 in the patched tree). Checked by reading the code, not by running it.
- check-pool-low-images now runs the image() path through ios_pool_alloc_range_vm, so in that fixture the 200 ms
  capped grace path runs under the "virtual_mutex held" flag, and the test passes with it. No host test covers the 4 s / 200 ms difference directly.
- check-monitor-cadence covers only footprint 0 (below 2400 MB). The new diag-quiet-defaults rule (unset = 300 cycles at
  2400 MB or more) has no host test.
