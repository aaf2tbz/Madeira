# Laptop status, 2026-11-29T05:50Z (UTC)

Now: Fixing the stale host tests from the apply-all (test-side follow-ups per fix).

Finished since last update:
- library-select.fix2 (typecheck clean)
- KK 0011 rev 2 (built into the iOS driver)
- dock-install-dir-wait-nul-1 (compiles)
- fix/game-lists-merged (game-list test passes, 80/109)
- dock-client-reseed rev 2 reviewed: PASS
- Mesa KosmicKrisp builds for iOS on the laptop

Left in the queue (3):
- Stale host tests: about 17 across batch 1-4, pp-unix-fixes, pp-audio-nan, get-help-screens-tidy, library-select, app-review-bugs
- Mesa side of the apply-all (kk-*, pp-kk-*) now that KK builds
- app-review-bugs-all rebase on the Get Help pair

Blocker: none
Live: Mesa build [563/563] Linking target src/kosmickrisp/vulkan/libvulkan_kosmickrisp.dylib
