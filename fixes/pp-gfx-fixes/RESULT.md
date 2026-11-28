# RESULT: pp-gfx-fixes

Checked on the Linux laptop against 0.2.180-og.

## Compile
- dxmt/0001: applies with `patch -p1` in dxmt/; dxmt_context.cpp passes an arm64ec clang++ syntax check with -DDXMT_PAGE_SIZE=4096 (the meson define; without it the unpatched file fails the same way). dxmt-d3d11-tex-trace, repo-backbuffer-probe-v2 and dxmt-enqueue-setevent all still apply after it: no overlap.
- vkd3d-proton 0006 and dxvk 0003-0009: NOT applied or compiled: the vkd3d-proton (4522cc1) and DXVK (b1a1c99) sources are fetched by build.sh and are not on the laptop (fetching them needs Cameron's yes). Read only.

## Review
- dxmt/0001: PASS. Moves queue_ above the contexts that use it during construction (member init order follows declaration order); the device_ half is already in our tree.
- vkd3d 0006: PASS WITH NOTES (read only). Adds KosmicKrisp to the Turnip-style padded/shifted BDA path for global buffers; off: MADEIRA_VKD3D_KK_BDA_ALIGN = 0. VK_DRIVER_ID_MESA_KOSMICKRISP (28) is what Mesa 26.3.1 KK reports; check the enum exists in vkd3d-proton v3.1's own Vulkan headers when compiling. Pads every KK global buffer (more memory). No overlap with kk-playport-pack / kk-archive-cap / kk-position-float4 (those are Mesa, this is vkd3d).
- dxvk 0003-0006: PASS WITH NOTE (read only). As REVIEW says, the shared-texture items do nothing without VK_KHR_external_memory_win32, which we do not have; no run-time switches.
- dxvk 0007/0008: diagnostics, default off (PLAYPORT_DESCRIPTOR_STATS, PLAYPORT_DXVK_MEMORY).
- dxvk 0009 (drain pending frees before an allocation fails): NOT reviewed in depth without the source; allocator change with no switch: the riskiest item, as REVIEW says.

## Update: DXVK and vkd3d-proton sources downloaded (Cameron's yes) and checked
Sources: DXVK b1a1c99 (v3.1.1) and vkd3d-proton 4522cc1 (v3.1), cloned from GitHub at the build.sh pins, with submodules.
- DXVK: our 0001-0002, then Playport 0003-0009, apply in order (0006-0009 with small offsets only, no fuzz). arm64ec clang++ -fsyntax-only, -std=c++17 (DXVK's meson setting), on every touched .cpp (dxvk_fence, dxvk_adapter, dxvk_image, dxvk_memory, dxvk_buffer, dxvk_context, dxvk_cmdlist, dxvk_descriptor_pool, dxvk_sparse, the new dxvk_descriptor_stats.cpp (added to meson.build by 0007), d3d11_device, d3d11_texture, d3d11_resource): all OK. Not a full meson build or link.
- vkd3d-proton: our 0001-0005, then 0006, apply in order (0003/0005 with offsets, 0006 clean). VK_DRIVER_ID_MESA_KOSMICKRISP exists in its bundled Vulkan-Headers. memory.c NOT compiled: it needs vkd3d_d3d12.h, generated from the .idl by widl at build time (not on the laptop).
Reviews above unchanged.
