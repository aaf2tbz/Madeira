# RESULT: vkd3d-kk-null-and-raw-view

Checked on the Linux laptop against 0.2.180-og.

## Compile
On vkd3d-proton 4522cc1 (v3.1, the build.sh pin, ~/src/gfx-src) + our 0001-0005: 0006 and 0007 apply cleanly (patch -p1, no offsets), and pp-gfx-fixes' vkd3d 0006 (memory.c only) applies with them: different files, any order. Not compiled: libs/vkd3d needs vkd3d_d3d12.h, made by widl at build time, not on the laptop. Checked by reading: both callers of vkd3d_buffer_view_get_aligned_view are updated for the new argument; vkd3d_bindless_build_mutable_type_list is made non-static and declared in vkd3d_private.h.

Numbering proposal: 0006-kosmickrisp-bda-64k-align (pp-gfx-fixes), 0007-mutable-null-type (this 0006), 0008-raw-view-clamp (this 0007).

## Review
- 0006 mutable null type: PASS. The mask uses `1u << VkDescriptorType`; the mutable type list only holds types 2-7 (SAMPLED_IMAGE ... STORAGE_BUFFER, no acceleration structure), so the shift is safe. Fallback: the set's init null type if it can hold it, else its first type. Off: MADEIRA_VKD3D_MUTABLE_NULL_TYPE = 0.
- 0007 raw-view clamp: PASS WITH NOTE. Only clamps when the SSBO descriptor covers the range (desc_is_raw && emit_ssbo); a shader that reads the typed companion past 2^28 elements reads out of range (it would have aborted before). Off: MADEIRA_VKD3D_RAW_VIEW_CLAMP = 0.

## Compile update 2026-11-28T18:17Z: PASS
widl: Ubuntu 24.04's mingw-w64-tools 11.0.1-3build1 (`apt download`, sha256 747dda9cd5a582f6c4d32f1e99c76f27f0fc2685ac341f39b6cb32333c9b7874 = the signed archive index), unpacked to ~/.local/opt (no sudo, not installed system-wide); x86_64-w64-mingw32-widl = Wine IDL Compiler 8.5, the 'widl-mingw-tools-fallback' kind vkd3d-proton's meson accepts. Cameron asked for it.
Tree: v3.1 + our 0001-0005 + pp-gfx 0006 + these 0006/0007. all 17 include/*.idl headers made with widl (`-h`, as include/meson.build does); vkd3d_build.h/vkd3d_version.h from their .in files; the GLSL shader headers stubbed (one array each: they are SPIR-V blobs, not code). arm64ec-w64-mingw32-clang -fsyntax-only -std=c11 -Wall with meson's -D flags on libs/vkd3d/memory.c, resource.c, state.c: no errors, no new warnings from these two patches (the one warning is pp-gfx 0006's, see that branch). Not linked.
