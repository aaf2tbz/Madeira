# RESULT: kk-upstream-backports

Checked on the Linux laptop against 0.2.180-og.

## Compile
Both apply on the REAL Mesa 26.3.1 tarball + our 0001-0009 (git apply; 0011 offset 33). Names checked: os_get_page_size (util/os_misc.h), mtl_device_recommended_max_working_set_size / mtl_device_current_allocated_size (bridge/mtl_device.h, .m and stubs), pdev->settings.disabled_workarounds; workaround bit 20 is unused (existing ones are 1-18) and MESA_KK_DISABLE_WORKAROUNDS=20 parses to it. Not compiled.

## Review
- 0010 page-size alignment: PASS. VkDeviceMemory size and heap alignment become 16 KB on iOS (was 4 KB): small allocations round up to 16 KB (a little more memory).
- 0011 95% working-set refusal: PASS WITH NOTES. (1) A real behaviour change on iOS: any allocation that would pass 95% of Metal's recommendedMaxWorkingSetSize now fails with OUT_OF_DEVICE_MEMORY before Metal is asked. The kernel panic it guards against is a macOS one; on iOS this may refuse allocations that used to work, if iOS reports a small working set. Watch the heaviest games (log line "Allocation could potentially trigger a known kernel panic"). Off: MESA_KK_DISABLE_WORKAROUNDS=20. (2) As upstream: if used > limit, `limit - used` wraps (unsigned) and nothing is refused.
- The macOS-27 block in kk_parse_environment_options does not touch bit 20, so it stays on for iOS 27 too.

## One KK order (all four branches), tested
Base: the real mesa-26.3.1.tar.xz + our kosmickrisp-ios-0001..0009. build-kosmickrisp.sh applies patches/kosmickrisp-ios-*.patch in name order with `patch -p1 --forward`, so the names ARE the order. Proposal:

| new name | from |
|---|---|
| kosmickrisp-ios-0010-archive-cap | kk-archive-cap (keeps its number) |
| kosmickrisp-ios-0011-os-page-size-alignment | kk-upstream-backports 0010 |
| kosmickrisp-ios-0012-oom-kernel-panic-guard | kk-upstream-backports 0011 |
| kosmickrisp-ios-0013-position-float4 | kk-position-float4 0011 |
| kosmickrisp-ios-0014..0027-pp-* | kk-playport-pack 0001..0014, in order |

Every patch applies in this order with `git apply` (oom-guard offset 33, playport 0013 offset 14; no fuzz, no rejects). The reverse order (Playport first) also applies (offsets only), so the order only matters for names.
Real overlaps (same file): kk_bo.c (oom-guard + Playport 0013: different hunks, both kept: the guard refuses BEFORE newHeap, 0013 logs only when newHeap/newBuffer still fail) and nir_to_msl.c (position-float4 + Playport 0008: different functions). Everything else touches separate files. Not compiled (no meson/mako, generated headers missing).


## Laptop fix (2026-11-29T05:44Z): kosmickrisp-ios-0011-oom-kernel-panic-guard-2.patch
REPLACES 0011 (same patch, one line): `if (used >= limit || size_B > limit - used)`. With uint64, once used passed 95% the old `limit - used` wrapped to a huge value and the guard let every allocation through. Applies on Mesa 26.3.1 + build/mesa-ios/patches + 0010 (offset 33). Compile: pending the laptop's iOS Mesa build.


## Compile (2026-11-29T05:47Z, laptop): PASS
The laptop now builds KosmicKrisp for iOS (build/mesa-ios/build-kosmickrisp.sh, Mesa 26.3.1 + build/mesa-ios/patches; host tools on LLVM 18; iOS side clang 21 + xtool ld64.lld through an xcrun stand-in). With 0010 + 0011 rev 2 applied on top: libvulkan_kosmickrisp.dylib builds and links, no errors, no warnings in kk_bo.c / kk_device_memory.c. Not device-tested.
