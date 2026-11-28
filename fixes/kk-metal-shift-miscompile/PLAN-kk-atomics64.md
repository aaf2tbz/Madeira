# Plan: KosmicKrisp 64-bit atomics (for DRG, Subnautica 2, and SM 6.6 games)

Online: https://github.com/athei/mesa/commit/a8a4de113 , https://github.com/Broyojo/hadron/tree/main/patches/mesa (0022, 0023, 0040, 0041, 0071). Status: plan only, nothing ported. Needs a laptop second review before any code.

## Why
- Memory says "KK lacks 64-bit atomics". vkd3d-proton gates SM 6.6 on `shaderBufferInt64Atomics` (our build/vkd3d-proton/patches/0003-kosmickrisp-shader-model-gates.patch lines ~63-66, plus its AtomicInt64 caps print). So games that need SM 6.6 (Subnautica 2 Nanite FATAL) can't get it on KK today. DRG is in the black-screen group. That DRG needs int64 atomics is unproven: no log line yet.

## What exists
| Source | Shape | Base | Applies to our 26.3.1 + 0001-0015? |
|---|---|---|---|
| athei/mesa a8a4de113 "kk: Implement 64-bit atomics" (Alexander Theißen, says it is based on Hadron) | one squash, 19 files, +950, new kk_nir_lower_atomic64.c (698 lines) | Mesa main ~Nov 8 (6384fd603) + 12 earlier athei kk commits (DGC, xfb, sparse, statistics, min/max...) | No: 22 rejected hunks in 14 files. Even on its own merge base, without the 12 earlier commits, the cherry-pick conflicts in 8 files (kk_device.c/h, kk_queue.c, kk_shader.c/h, descriptor_set/types, meson). |
| Hadron patches/mesa 0022 buffers+shared, 0023 image int64, 0040 wait for queue idle before switching to locked mode, 0041 lock 64-bit loads/stores, never enter after timeout, 0071 lock without lane turns, longer wait | 5 separate patches, "Generated-by: LLM" in each | Mesa b7f768424 (Nov 23) + Hadron 0001-0021 | No: every file fails, because they sit on 21 earlier Hadron KK patches |

Design (both): Metal has no general 64-bit atomics, so a NIR pass turns them into a spin lock taken from a device-owned arena (athei: 2^20 words = 4 MiB; 4096 words deadlocked fragment shaders on M5 Max), with a timeout that reports and skips. Loads become plain loads after a fence. athei adds a per-subgroup lock for compute (its table: 16384 invocations on one word, 217 ms down to 0.58 ms). Hadron 0071 instead drops "lane turns". These are two different answers to the same contention problem, so pick one (one approach per problem, Conflicts section).

## Options
A. **Backport onto 26.3.1 (recommended).** Take Hadron's split patches in order (0022, 0040, 0041, 0071, then 0023 for images), hand-resolve them against 26.3.1, and pull in only the prerequisite they touch: the queue wait-idle helper, and the storage-image descriptor carrying base array layer for 0023. Compare each step with athei's squash, and keep athei's 2^20-word arena size (its deadlock note is measured). Smaller steps make it easier to bisect a hang.
B. **Move KK to a Mesa main snapshot** (b7f768424 or athei's base) and rebase our 0001-0015. Main is 44 kk/poly commits past the 26.3 branch point. This brings many fixes, but it is a whole-driver change across every game, not one fix. (The no-version-bump rule is about Wine, but the same caution applies.) Keep it as a later, separate decision for Cameron.

## Must check before coding
1. Which Apple GPU families have native 64-bit atomic min/max in Metal (`atomic_ulong`; we recall Apple8+/M2+, unverified). iPad M4 and iPhone18,2 should qualify, so the native path must be chosen by family at runtime, not at build time.
2. Whether the lock arena (4 MiB) plus the timeout path work on iOS memory limits, alongside our 0011 OOM guard.
3. A GPU hang turns into a timeout rather than a kernel panic: test on iPad first, never iPhone first.

## Off switch and tests
- `MADEIRA_KK_ATOMIC64=0` stops advertising shaderBufferInt64Atomics, shaderSharedInt64Atomics and VK_EXT_shader_image_atomic_int64 (that's today's behaviour), and vkd3d then drops back below SM 6.6 by itself through patch 0003.
- Tests: Subnautica 2 (expect the Nanite FATAL to change), DRG dx12, RE4 (regression: it works today with d3d12-tiled-resources), one dx11 game (regression). Quote log lines; otherwise "unproven".
- Licence: Mesa MIT (Hadron says its patches carry each project's licence). Credit athei and Hadron (Broyojo). Hadron marks them LLM-generated, so review them line by line.

## Steps
1. Laptop second review of this plan (build thread).
2. Write a 0016 from Hadron 0022 on 26.3.1, then compile-check on the laptop.
3. Add 0040/0041/0071, then 0023, and compile each one.
4. Do one iPad test per turn (Subnautica 2 first).
Related: pending-prs/kk-metal-shift-miscompile (0012-0015) and kk-upstream-backports (0010-0011) go first. They apply cleanly together.
