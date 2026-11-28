# RESULT: vk-bc-decode

Checked on the Linux laptop against 0.2.180-og.

NOT in 0.2.180; applies cleanly (patch -p1 at the root).
Compile (iOS SDK clang, the build's flags where possible): vk_bc_decode.cpp and dxmt_bcn.cpp: no errors or warnings. vk_bc6h.c: no errors, 1 warning (unused 'partition_table2', from Mesa's table: harmless). vk_bc_emul.c: NOT compilable here: with build.sh's -D__WINESRC__ it includes wine/vulkan.h, which needs the win32u build's -include config_ios.h, which includes the Mac configure's config.h (not on the laptop). Without __WINESRC__ it wants <vulkan/vulkan.h> (not in the iOS SDK).
Review: PASS WITH NOTES (from the code and REVIEW.md's second review): only active per format when the host GPU lacks BC sampling (A14-A16), off MADEIRA_VK_BC_DECODE=0; shadow memory capped by MADEIRA_VK_BC_SHADOW_MB (default 1024 MB), with a vkDeviceWaitIdle over the cap: a stall when it hits. The reviewer's fixes (no writes into app memory, no wait under the lock) are in. Needs the A14-A16 device test (Buckshot Roulette).
