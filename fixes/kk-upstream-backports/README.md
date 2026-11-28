# kk-upstream-backports (WRITTEN Nov 28 by fork deep scan; not compiled)

Two upstream Mesa main commits (MIT, cherry-picks) that are not in Mesa 26.3.x, for build/mesa-ios/patches/:

1. kosmickrisp-ios-0010-os-page-size-alignment.patch = Mesa 1558388535b1 "kk: query the OS page size for
   allocation alignment" (Nilton Perim Neto, MR 45796, reviewed by squidbus). kk_AllocateMemory aligned every
   VkDeviceMemory to 4096; iOS pages are 16 KB. Now uses os_get_page_size (4096 fallback).
2. kosmickrisp-ios-0011-oom-kernel-panic-guard.patch = Mesa 0db4e290 "kk: Avoid kernel panic due to out of
   device memory in Metal" (Aitor Camacho, MR 46368), kk_bo.c hunk only. Refuses a heap allocation that would
   pass 95% of recommendedMaxWorkingSetSize with VK_ERROR_OUT_OF_DEVICE_MEMORY instead of letting Metal fail
   badly. (Docs hunk and a macOS-27-only enable line left out.)
   Off switch: env MESA_KK_DISABLE_WORKAROUNDS=20 (KosmicKrisp's own workaround switch).
   Risk: a game that today squeezes past 95% gets an allocation error instead. Unproven for any game.

Why (UNPROVEN): KosmicKrisp games (Subnautica 2 "Nanite transient allocator FATAL", Detroit, RE4) run near
iOS memory limits; 0010 is plain 16 KB-page correctness. No log line ties either to a failing game yet.

Checked: both apply (git apply --check) on Mesa staging/26.3 (from github.com/fab918/mesa, a mirror fork;
the 26.3.1 tarball is not reachable from the cloud) AFTER our kosmickrisp-ios-0001..0009 patches.
Source of the upstream history: github.com/niltonperimneto/mesa main (a fork that tracks Mesa main).
