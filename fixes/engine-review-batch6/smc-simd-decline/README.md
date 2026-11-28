# smc-simd-decline (engine review E389, marker ml-erE389)

## What
On iOS, a store into a page the emulator watches for self-modifying code (the SMC path, ml657 in `FEX/Source/Windows/ARM64EC/Module.cpp`) is handed to FEXCore's `HandleUnalignedAccess` unless the bcd fast path knows it. For plain FP/SIMD stores, no handler family in `Arm64.cpp` can ever match. These are STR Q/D/S/H/B with an unsigned offset, STUR Q, and the pre/post-index SIMD forms. So FEXCore always declines them and prints `Unhandled JIT SIGBUS: PC .. Instruction ..` for a write the SMC code has already handled. Before declining, it also takes the backpatch path (per the bcd fast-path comment: a CASAL and a release store into the RX view, which Wine has to emulate).

The patch adds `IosSmcSimdStoreDecline`, which decides these encodings first. It has the same result as before (claimed, Pc unchanged) and logs them as `[smc-simd]` with the fault address and that page's state, protection, type and allocation base. That is 16 lines, then every 100,000th.

Also, the existing `[sigbus-diag]` decline line now carries `fault=` and `fault-page[...]`: the SMC path's FaultAddress, or ExceptionInformation[1] on the 80000002 path. This is the "add si_addr and the protection" request.
- Caveat: Wine dispatches 80000002 with no parameters on both of its paths: the Mach alignment path (signal_arm64_ios.c:10491) and bus_handler's `rec`, whose si_addr only goes into the separate access-violation record `vrec`. So on the 80000002 path the line says `fault=0(not given)`, and only the SMC path has the real address. Passing it on the 80000002 path would be a separate Wine change. It is not made here, because changing the exception record a game sees needs its own review.

## Why (0.2.180 source + batches 1-4)
- The message is `FEX/FEXCore/Source/Utils/ArchHelpers/Arm64.cpp:2624`, printed when every family check declines.
- A 2,000,000-sample check of the new masks against every family mask/value pair in Arm64.cpp (CASPAL, CASAL, ATOMIC_MEM, LDAPUR, STLUR, LDAXP, STLXP, LDAXR, LDAR, LDAPR, STLR, STLXR, LDR, STR, LDUR, STUR, STP) found 0 overlaps. So FEXCore cannot do anything with these except decline.
- STUR B/H/S/D (opc<1> = 0) are left out on purpose: `STUR_INST` ignores bit 26, so FEXCore can match them.
- Mask checks: 3d800001 (STR Q1,[X0]), 3c9c00c1 (STUR Q), fd000420 (STR D) and 3c810c20 (STR Q pre-index) are taken. 3dc00001 (LDR Q), f9000001 (STR X), fc1f8020 (STUR D), 3cc10420 (LDR Q post), 3cdf0020 (LDUR Q) and ad000420 (STP Q) are not taken.
- Log evidence (tModLoader run 5, relayed by the tModLoader thread): 893 `Unhandled JIT SIGBUS` lines on 0x3d800001 and 0x3c9c00c1 across 14 threads, next to "8,277,000 SMC writes handled" and 0 "Unhandled exception". That fits SMC-path declines, not bus errors (inferred). Run 5's `[sigbus-diag] ... smc|sigbus` lines would settle it.

## Games
- tModLoader (direct-bat run 5): log noise, certain if the lines are `smc`. Whether skipping the backpatch path for these stores helps its stall after "SDL Audio Driver:" is unproven.
- Any .NET/Unity game with heavy SMC (Mono backpatcher pages): fewer exceptions per SIMD store (inferred).

## Off switch
```
env.MADEIRA_FEX_SMC_SIMD_DECLINE = 0
```
0 sends these stores to HandleUnalignedAccess again, as before. The `fault=` field rides on the existing `env.MADEIRA_SIGBUS_DIAG` switch.

## Online
Searched "FEX-Emu Unhandled JIT SIGBUS" (nothing specific to this case) and Darwin SIGBUS for protection faults (https://developer.apple.com/forums/thread/712309 ; https://lists.apple.com/archives/darwin-kernel/2003/Apr/msg00003.html: PROT_NONE gives SIGBUS on Darwin).

Build: rebuild xtajit64.dll (fex-arm64ec). Apply after batch 4 with `patch -p1` (Module.cpp taken from the batch-4 stack).
