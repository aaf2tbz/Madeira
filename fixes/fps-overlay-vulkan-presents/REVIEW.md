# fps-overlay-vulkan-presents (Nov 29, black-screen thread)

Problem (Cameron, Nov 29, iPad 0.2.181): FPS overlay shows nothing on Elden Ring (vulkan = kosmickrisp, d3d12 = vkd3d). Nov 28 Elden Ring run also showed "0 FPS" on its title/privacy screens while drawing.

Cause (from 0.2.180 source; 0.2.181 not checked):
- FPSOverlay.swift:519/528 reads madeira_shown_frame_count() (Winios.m:1806) = madeira_frame_count() minus hidden-window frames.
- madeira_frame_count() (WiniosGL.m:287) = madeira_get_present_count() (DXMT winemetal_unix.c:3657, bumped only in DXMT's present path) + gl_present_count (GL presenter).
- KosmicKrisp presents via Mesa's src/vulkan/wsi/wsi_common_metal_layer.m (presentDrawable inside Mesa). Nothing there bumps either counter: none of build/mesa-ios/patches/kosmickrisp-ios-000[1-9] touches a Madeira counter. So every Vulkan-on-KK game reads 0 FPS. MoltenVK presents have the same gap (not fixed here).
- Same counter feeds AutoTest (AutoTest.swift:279), the session summary (SessionSummary.swift) and Library.swift:6127 perf cells, so those also read 0 frames on KK games.

Online: none needed beyond source reading; no upstream issue (this is Madeira's own counter).

Fix:
1. app-counter.patch (written, against 0.2.180 WiniosGL.m): adds `void madeira_vk_frame_presented(const void *layer)` that bumps vk_present_count and calls madeira_frame_mark(layer); madeira_frame_count adds vk_present_count. Off switch: env.MADEIRA_FPS_COUNT_VK = 0. Needs getenv (stdlib.h; Foundation import should already cover it, confirm at compile).
2. KosmicKrisp side (TO WRITE on the laptop; Mesa 26.3.1 source not reachable from the cloud): new patch build/mesa-ios/patches/kosmickrisp-ios-0010-madeira-present-count.patch in src/vulkan/wsi/wsi_common_metal_layer.m:
   - `extern void madeira_vk_frame_presented(const void *layer) __attribute__((weak_import));` under `#if TARGET_OS_IPHONE` (patch 0001 already adds an iOS guard there).
   - Right after the `[drawable present]` / `presentDrawable` call in the present function: `if (madeira_vk_frame_presented) madeira_vk_frame_presented((__bridge const void *)metal_layer);`
   - Weak so desktop/other hosts link without the symbol. KK is a dylib loaded into the app: confirm the symbol is exported from the app binary (same as madeira_frame_mark, which DXMT's unix side reaches weakly).
3. Hidden-window filter: the KK layer is Madeira's per-window layer, so MadeiraWindowMetalLayer.nextDrawable already counts hidden frames; check [vk-surface] uses that class, else hidden Chromium presents would add ~10 fps.

Test: Elden Ring on iPad (title screen), overlay should read ~60 and session summary frames > 0. Also a DXMT game (golden) to confirm no double counting (DXMT presents don't go through KK).
