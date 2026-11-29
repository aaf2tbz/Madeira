# Laptop status, 2026-11-29T05:53Z (UTC)

Now: 3 helpers are fixing the 18 stale host tests in parallel (own tree copies, no pushes); I check and push their test patches.

Finished since last update:
- library-select.fix2, KK 0011 rev 2, dock-install-dir-wait-nul-1, fix/game-lists-merged pushed
- dock-client-reseed rev 2: PASS
- Mesa KosmicKrisp builds for iOS on the laptop

Left in the queue (3):
- 18 stale host tests (6 engine batch 2-4, 6 batch 1/3 + dock + d3d9 + swap-diag, 6 pp-unix / pp-audio / Get Help / library-select)
- check-game-setup-share, check-run-status: wait for an app-review-bugs-all rebase
- Mesa side of the apply-all (kk-*, pp-kk-*)

Blocker: none
Live: Mesa build [563/563] Linking target src/kosmickrisp/vulkan/libvulkan_kosmickrisp.dylib
