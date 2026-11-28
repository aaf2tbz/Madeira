# vk-bc-decode: BC1-5/BC6H/BC7 textures on Vulkan GPUs without BC sampling (A14-A16)
Why: Buckshot Roulette (A14), Until Then: every Godot 4 texture load fails because MoltenVK reports no BC and the games ship only BC (notes/buckshot-roulette-2026-11-15.md, plans/vulkan-bc-texture-decode.md). A17 Pro and A19 Pro report BC natively ([vk-bc-probe] lines in logs/) and are untouched.
Online: nothing new searched for this patch; precedent = MoltenVK/DXVK CPU decode ideas in the plan, decoder = our own DXMT dxmt_bcn (also used by madeira-d3d12 mad_bcn.cpp). BCD not looked at.
Off switch: env.MADEIRA_VK_BC_DECODE = 0 (log "[vk-bc-emul] off"). Only active when the host GPU lacks BC sampling, decided per format from the host's own format properties.
Apply: patch -p1 in Madeira/ (dry-run OK on 0.2.180). New: build/win32u-unix/vk_bc_emul.c, vk_bc_decode.cpp. Edited: vulkan_ios.c (ios_vulkan_sym passes through madeira_vkbc_wrap_sym), build.sh (compile C + two C++ files).
Design: wraps the host vkGetInstanceProcAddr/vkGetDeviceProcAddr (host handles only, no Wine thunk edits). Reports textureCompressionBC + BC format support, clears the feature bit in vkCreateDevice, creates BC images/views as RGBA8/R8/RG8 (BC1_RGB view gets alpha swizzle ONE), turns vkCmdCopyBufferToImage(2) into a copy from a shadow buffer (64 MB host-visible chunks) that is filled by decoding at vkQueueSubmit(2) time.
Host check DONE: gcc -Wall clean against Vulkan 1.3.275 headers; mock-driver test (test_vkbc.c, real DXMT decoder) passes: feature on, BC format props, device create clears then restores the bit, image/view format swap, copy rerouted, solid-red BC1 block decodes to ff0000ff.
NOT done (laptop/build thread): compile with Wine's wine/vulkan.h and the iOS toolchain (build.sh), device test on an A14-A16 phone with Buckshot Roulette (vulkan = moltenvk). Log lines to look for: "[vk-bc-emul] physical device ... emulating 14 BC formats", "first BC image", "decoded N BC regions".
Update 2 (Nov 28): BC6H added (vk_bc6h.c = Mesa 26.2.4 src/util/format/texcompress_bptc_tmp.h decode path, MIT, notice kept; output RGBA16F; sanity-tested: zero block -> 0,0,0,1.0; all-ones 10-bit endpoint -> 0x7bff). Shadow memory capped: env.MADEIRA_VK_BC_SHADOW_MB (default 1024); over the cap it vkDeviceWaitIdle()s and gives back the shadow data of already-submitted ONE_TIME_SUBMIT command buffers (never of reusable ones). Mock test covers both (30 command buffers x 200 copies at a 1 MB cap: reclaim ran, all 6000 copies rerouted).
Second review (independent reviewer, ASAN/UBSAN fuzz of all decoders for widths/heights 1-13 and a 3-layer rowLength/imageHeight copy test): no crash or corruption in the main path; no-op on native-BC GPUs. Findings and what was done (Nov 28):
- Wrote into application memory through const casts (pViewFormats, pEnabledFeatures): FIXED, private copies used, application memory never written (test uses read-only arrays).
- vkDeviceWaitIdle under g_mu (deadlock risk): FIXED, the wait runs without the lock; jobs submitted before the wait are marked and freed after it. Repeated waits when nothing is reclaimable: FIXED (blocked flag until a chunk is freed).
- VkFormatProperties3 not patched: FIXED. Secondary command buffers (vkCmdExecuteCommands) never decoded: FIXED (hooked).
- BC6H reserved-mode alpha 0x0001 instead of 1.0: FIXED. BC1_RGB alpha only handled for the A slot: FIXED (r/g/b = A also read 1).
- NOT fixed (design limits): VkImageFormatListCreateInfo inside vkGetPhysicalDeviceImageFormatProperties2 / vkGetDeviceImageMemoryRequirements is not swapped; staging data is read at submit time, so a staging buffer filled by an earlier GPU copy in the same submission reads stale; a reusable (non-one-time) command buffer resubmitted while the previous run is in flight re-decodes into the same shadow region; vkDeviceWaitIdle is not synchronised with other threads' queue presents.
Host check after fixes: gcc -Wall clean, mock test ALL PASS also under ASAN+UBSAN.
Known gaps / risks (UNPROVEN until device test):
1. BC6H decode is Mesa's, not compared against a second reference decoder (pip was blocked in this sandbox).
2. Decode runs single-threaded on the submitting thread; large BC7 loads may stall a frame.
3. If the cap is hit and nothing is reclaimable (non-one-time command buffers), that upload is skipped (texture stays blank), logged once.
4. vkCmdCopyImageToBuffer from an emulated image, and BC images as storage/attachments, are not handled.
5. Wine header differences (VkMemoryMapInfoKHR vs VkMemoryMapInfo, PFN names, VkFormatProperties3) may need small fixes on the first real compile.
Conflicts: none known; no other fix touches ios_vulkan_sym. Credit: BC1-5/7 decoder by DXMT (Madeira's copy); BC6H by Intel/Mesa (MIT).

## Second review (Claude API, Nov 28 2026)
Independent pass by claude-opus-5-5 (adaptive thinking) from the patch, README/REVIEW and excerpts of the 0.2.180 source. It had no compiler and no device, so 'unproven' means not shown by the text it saw. Its source excerpts were incomplete for Wine/FEX/build files, so 'applies' claims are replaced by the real `patch --dry-run` result below.
Apply check (patch --dry-run on merged 0.2.180 tree): 0001-vk-bc-decode.patch: p1 OK
Verdict: INCOMPLETE (model ran out of output tokens; partial text below, unverified).

