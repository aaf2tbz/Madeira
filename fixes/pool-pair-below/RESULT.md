# RESULT: pool-pair-below (laptop, 2026-11-30T01:57Z; second review, independent)

**Verdict: FAIL — do not device-test yet.** The Swift is sound and opt-in, but unproven point (3) is real.

## Done
- Applies at fuzz 0 on my 0.2.182 tree. It touches StikJITHelper.swift only, so there is no file collision with step 05 halo, which is in virtual_ios.c/loader_ios.c.
- tests/host/check-pool-pair-below.py: PASS (both checks).
- Swift whole-app typecheck with the catalog entry: 0 new errors.
- ConfigCatalog entry added: fixes/pool-pair-below/pool-pair-below-catalog.patch adds `pool-pair-below` (bool, default 0, Memory & JIT pool) to BOTH build/tools/gen-config-catalog.py (so a regen keeps it) and ConfigCatalog.generated.swift, the same format as pool-pair. check-config-catalog.py was not run: it needs a git checkout.

## The README's three unproven points
1. **The allocators honour the hole: proven.**
   - Head bump (virtual_ios.c:3276/3408/3542), skip pieces (3572), the free count (3940) and tail carves (38123 ios_pool_holes_tail_start) use hole_off/end_eff + hole2.
   - The big-image slot is placed outside the hole (ios_pool_big_layout :285). The warmer skips it (`IOS_POOL_IN_HOLE`, 1220-1225).
   - The freelist and recycle only get ranges that were handed out.
   - There is no size limit on the hole (parse :20952). hole2/pool-mid don't conflict.
2. **The RW alias is separate: proven.** mapSplitAlias/mapLowAlias reserve a new range (~1.4 GB, hint 0x7000000000), and its hole part is VM_PROT_NONE (max NONE). It doesn't overlap the exe window. But rw + (exe address − rx) lands in that PROT_NONE part, see 3.
3. **REFUTED. Hot paths treat [rx, rx+size) as pool without a hole test**, so with the exe window inside the span, exe-image addresses count as pool memory:
   - signal_arm64_ios.c:2367 `ios_write_alias`: `return rw + (addr - rx)`, so exe writes are redirected into PROT_NONE.
   - signal_arm64_ios.c:2387 `ios_alias_write_is_trapped` returns 0 for pool addresses. The guest write protection of exe pages (FEX SMC write-protect, read-only sections, write-watch) is then skipped. **Worst.**
   - signal_arm64_ios.c:5504, the store emulator: `in_jit` → `rw_addr = rw + (fault_addr - rx)` stores into PROT_NONE inside the exception path.
   - FEX FEXCore/Source/Utils/ArchHelpers/Arm64.cpp:432 `IosAtomicWritableAlias`: unaligned atomics on exe .data go into the hole.
   - server_ios.c:846 `ios_reply_rw_alias`: a server reply into a non-writable exe page goes to the alias.
   - signal_arm64_ios.c:4264: an exec fault at an exe address takes the "IN JIT pool" branch, so image translation and the ml691 W^X re-promote are skipped.
   - Weaker, guard or log only:
     - signal_arm64_ios.c:1213, 3101 (ios_fault_pc_is_jit) and 7022
     - virtual_ios.c:703, 1538, 20446/20462/20479 and 40584
     - server_ios.c:3770
     - FEX CallRetStack.h:310 and Core.cpp:2534 (exe addresses accepted as call targets)
   - Safe: virtual_ios.c:39119 and 7554/7960.
   - StikJITHelper.swift:1172 already says the window inside [RX, RX+size) is something "which ntdll and FEX treat as pool memory".

## Needed first
A helper such as `ios_jit_rx_in_pool(a)` that also excludes the hole (the native ios_jit_hole_*, not the _eff bounds), used at signal_arm64_ios.c:2367/2387/4264/5504 and server_ios.c:846, plus a matching WINE_IOS_JIT_HOLE check in FEX Arm64.cpp:432.

## Swift notes
- Opt-in and scoped (pool-split + windowHeld + no pair above + pairBelowOn). gapMayHoldWindow defaults to false.
- The fallback comment "A alone is as large as the single run" is only true when the largest run is the one below the window (true for Requiem, not in general).
