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


## 2026-11-30T04:31Z: re-review WITH pool-pair-below-native.patch — **WHOLE-BUILD ITEM (FEX rebuild, ntdll-unix rebuild)**

**Verdict: FAIL as sent → PASS WITH NOTES with the laptop's follow-up.** Ship **pool-pair-below-native-182.patch** instead of pool-pair-below-native.patch.

- **Apply**: pool-pair-below.patch, pool-pair-below-catalog.patch: OK on 182. pool-pair-below-native.patch: 7 of 8 hunks OK. Hunk 8 (signal_arm64_ios.c in_pool_rx at ~7022) FAILS on 182: its context line is from 0.2.180 (`fa >= 0x7C00000000ULL`; 181 has `ios_in_fex_arena( fa )`). It is rebased by hand in -182.
- **Tests**: check-pool-pair-below.py PASS; check-pool-pair-below-native.py PASS (after the hunk 8 fix).
- **Builds**, with both patches on 182, which already has halo step 05 and atomic-byte step 06:
  - FEX ARM64EC (libarm64ecfex.dll) and WOW64 (libwow64fex.dll): both link, 0 errors, no warnings in Arm64.cpp.
  - ntdll-unix virtual_ios.c, signal_arm64_ios.c, server_ios.c: iOS clang syntax compile, warning sets identical to 182, 0 errors.
- **Segment size**: ntdll-unix objects virtual_ios/signal_arm64_ios/server_ios: __bss/__data/__common/__thread_bss identical before and after (+0). FEX: function-local `static uint64_t HoleOff[2], HoleEnd[2]` = +32 bytes .bss in FEXCore. No static arrays added.
- **Second review, round 1** (on native.patch): FAIL. It found five sites still using the plain [rx, rx+size) test:
  - **dangerous**: signal_arm64_ios.c [ec-bounce-pool] NtContinue/set-context resume (~9380): a resume to game.exe+X skipped the emulation bounce, so x64 bytes ran natively.
  - **dangerous**: the SIGBUS store fallback (~16276): raw store into the hole's PROT_NONE RW alias.
  - ios_store_split_crossing (~3439): a page-crossing store into the exe was refused.
  - the x18 trampoline (~11704) and the subfloor skip (~14208).
- **Laptop follow-up (in -182)**:
  - Those five, plus round 2's three: the SIGBUS virtual_handle_fault repair gate (~16371; exe guard/write-watch faults were excluded from repair), and the ml1276/ml1283 Mach-path split-store emulators (~6102, ~6194).
  - All use ios_jit_rx_in_pool. Unused size locals were removed.
- **Second review, round 2** (fresh reviewer, on the first five): PASS WITH NOTES. Each change is correct, and with no hole or only the default stack hole behaviour is unchanged, except that stack/placeholder addresses no longer get the PROT_NONE alias (strictly better).
  - Remaining plain range tests (signal_arm64_ios.c 1215, 7596, 9305, 9525, 10228, 12326, 12335, 16147, 16470; server_ios.c 1875, 3771; virtual_ios.c 40596; FEX Core.cpp 2397) were classified log/guard-only or "ours" checks.
  - 9305/9525 dereference a pc in the top half of the span (a pre-existing risk).
  - The last three fixes (6102/6194/16371) are the same pattern as reviewed ones, but have not had their own independent pass.
- **Default-case note (affects every game)**: pool-split is on by default, so WINE_IOS_JIT_HOLE (the main stack plus placeholders) is often set. With this patch, faults at those addresses stop being redirected into the PROT_NONE alias. The reviewer judged that a fix, not a risk. It still makes the native patch a whole-build change for everyone, not just opt-in.
- FEX learns the hole from WINE_IOS_JIT_HOLE/HOLE2 (ContentView.swift:3700, inherited by children). FEX skips ntdll's validation of those values, and `Probed = true` before the parse widens an existing first-call race slightly.
