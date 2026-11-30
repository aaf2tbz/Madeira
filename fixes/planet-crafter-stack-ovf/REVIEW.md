# REVIEW: planet-crafter-stack-ovf (laptop wrote it; second review by a separate reviewer)

## The three questions, from the 181 source
1. **Is 80000002 a real misalignment, wrongly relabelled?** Probably neither a misalignment nor a stack overflow (likely, not proven without the log).
   - What reaches bus_fatal: an unreadable target gets `rec = vrec` (EXCEPTION_ACCESS_VIOLATION, signal_arm64_ios.c:16753). A permission fault (FSC != 0x21) also gets `rec = vrec` (:16935).
   - Only a readable, truly misaligned target that the emulators refused, or a target in the JIT pool, keeps 80000002.
   - The ml612 log text says "reclassifying 80000002" as a fixed string, whatever rec holds. So the real code was most likely c0000005, for an address 16 KB below a VirtualAlloc'd stack (guard or unmapped).
   - The relabel also forces ExceptionInformation[0] = 1 (write).
   - Yes: ml612's check (:17096) looks only at the fault address against EmulatorStackLimit, not at sp, so it relabels such a fault as c00000fd.
2. **Why used=0KB?** The log prints `(sbase > sp ? sbase - sp : 0) >> 10`, so sp was at EmulatorStackBase or within 1 KB below it.
   - FEX's JIT code does run on the emulator stack: Dispatcher.cpp:184-187 swaps to it, and Module.S:328 loads `ChpeV2CpuAreaInfo->EmulatorStackBase` into sp.
   - So the thread was at the top of its emulator stack, and the faulting access was about 270 KB below sp. That is a pointer into memory just below the emulator stack, not a push off its bottom. (My first draft's premise "x64 runs on its own stack, RSP = sp" was wrong. The reviewer caught it and the patch was changed to the sp-distance test.)
3. **`smc #1 declined ... kind=store-pair size=32`, related?** Most likely a different fault.
   - FEXCore HandleUnalignedAccess decodes only atomics (CASPAL/CASAL, LDAR/STLR, LDAPUR/STLUR, LDAXR/STLXR, LSE). Its only STP match is the backpatched DMB+STP form (FEXCore Utils/ArchHelpers/Arm64.cpp:2618), so a plain 32-byte q-pair store is declined.
   - That one decline is on FEX's SMC path (a self-modifying write, retried and handled), while the 149 hits are SIGBUS below the emulator stack. Unproven without the log.

## Second review: PASS WITH NOTES (after the sp-distance change)
- Variables are in scope (so_teb, slimit, sbase, fault; pc and bus_ctx are function-scope). The static init race is benign (same value, the esr_dir pattern). gate_n can lose counts (log sampling only).
- The off switch is exact: `=0` gives 0.2.181 behaviour.
- With the gate, the game most likely gets c0000005 (FEX's ResetToConsistentState reconstructs the guest RIP for it). That is more honest than c00000fd, but Mono may still die.
- Suggested next diagnostic (not in this patch): log the guest RSP register and the ESR on the NOT-relabelled line, to tell a real guest-stack overflow from a stray pointer.
- Compile: iOS clang syntax compile of signal_arm64_ios.c, -Wall set identical before/after, 0 errors.
