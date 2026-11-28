# vkd3d-proton: two KosmicKrisp fixes from Hadron

Online: https://github.com/Broyojo/hadron/tree/main/patches/vkd3d-proton (Hadron also pins vkd3d-proton v3.1, the same commit 4522cc1a we ship).

Apply after our build/vkd3d-proton/patches 0001-0005. Both checked with git apply on v3.1 + 0001-0005.

| Patch | What | Off switch |
|---|---|---|
| 0006 mutable null type | The null-descriptor template wrote an image null into the raw-buffer mutable set (and a buffer null into the typed set). That is invalid usage, and KK sizes mutable descriptors by their type list (16 bytes for buffers, 64 for sampled images), so it **wrote past the end of the set**. That is memory corruption in any vkd3d game that writes null descriptors. | `env.MADEIRA_VKD3D_MUTABLE_NULL_TYPE = 0` |
| 0007 raw view clamp | A raw/structured SRV/UAV over more than maxTexelBufferElements (KK: Metal's 2^28) made an over-limit texel buffer view, which Metal kills with a failed assertion (Hadron saw it in Jurassic World Evolution 2 at start-up). The view is now clamped; the SSBO shaders read still covers the whole range. | `env.MADEIRA_VKD3D_RAW_VIEW_CLAMP = 0` |

Credit: Broyojo (Hadron). Licence LGPL-2.1, the same as vkd3d-proton. Hadron marks its patches as LLM-generated, so review them line by line.

Which of our games: unproven. A grep of logs/ for vkd3d's "more elements in a typed buffer" FIXME found nothing, but our runs log at the default level, which hides FIXMEs. 0006 affects every DX12 game on KK (RE4, Detroit, Cyberpunk, the black-screen group).
