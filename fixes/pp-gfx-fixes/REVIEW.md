# REVIEW: pp-gfx-fixes (vkd3d-proton, DXVK, DXMT fixes ported from Playport)

- Source: github.com/playportdev/playport patches/vkd3d-proton 0007, patches/dxvk 0001/0003/0004/0005/0006/0008/0009, patches/dxmt 0006 (second half).
  GPL-3.0-or-later repo; vkd3d-proton/DXVK patches are offered under those projects' licences (LGPL-2.1+ / zlib). Credit: the Playport authors. Not BCD.
- Where: vkd3d-proton/patches/ and dxvk/patches/ drop into build/vkd3d-proton/patches and build/dxvk/patches (numbering continues after ours: vkd3d 0006, dxvk 0003-0009).
  dxmt/0001 applies with `patch -p1` in the dxmt tree (build/dxmt-patches/apply.sh takes it).
- Checked in the cloud: all applied in order on a fresh checkout of vkd3d-proton 4522cc1 (v3.1) + our 5 patches, DXVK b1a1c99 (v3.1.1) + our 2, and the dxmt tree of 0.2.180
  (`patch -p1 --dry-run`). NOT built, NOT device-tested.
- vkd3d 0006 (Playport 0007): KosmicKrisp returns a global buffer's GPU address aligned to Metal's page, not D3D12's 64 KiB, so a buffer's low address bits can be off
  (DIRT 5 drew a black world / zero draw arguments; their evidence). Now every KK global buffer is padded and shifted as Turnip's already are.
  Off: `env.MADEIRA_VKD3D_KK_BDA_ALIGN = 0` (our addition; Playport had no switch). A lead for our DX12 black screens (Elden Ring, DRG); UNPROVEN for ours.
- dxvk 0003-0009: 0003 no shared handle for an image/fence the device cannot share (KosmicKrisp has no external_memory_win32), 0004 D3DKMT adapter for a
  device without LUID, 0005 log shared textures, 0006 share a texture made unshared when GetSharedHandle asks (Valheim/Unity video intro black on Vulkan), 0007 and
  0008 are default-off descriptor/memory diagnostics kept only because 0009 sits on top of them, 0009 drains pending frees before an allocation fails (Witcher 3 render thread crash).
  No runtime off switch in any of them (Playport added none). 0009 touches the allocator: the riskiest item; drop 0009 (and 0007/0008) first if a golden game regresses.
  DEPENDENCY: the shared-texture items need VK_KHR_external_memory_win32 in winevulkan/win32u (Playport wine-unix 0034 + madeira-unix 0131), which we do not have; without it they do nothing.
- dxmt 0001: queue_ declared and initialised before the command contexts built from the same constructor. Our tree already carries the device_ half (same comment text).
- Not taken: vkd3d 0001-0003 (already ours via NutsEmu patches), dxmt 0009/0010 (already ours), dxmt 0002 (hold Metal commits in background; our winemetal differs, hand port lead), diagnostics.
- Needs: laptop compile check + second review; DX12 black-screen thread should test vkd3d 0006; Unity-video games for dxvk.
