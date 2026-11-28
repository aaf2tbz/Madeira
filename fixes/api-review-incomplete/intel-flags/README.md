# intel-flags (Overwatch 2 candidate), rev=intel-flags-1

**Credit: BOR1NG (Avery Felts), https://github.com/aaf2tbz.** Ported from his MetalSharp-Wine FEX patch 0031, "FEXCore: Match x86 results for flags left undefined by the ISA" (https://github.com/metalsharp/MetalSharp-Wine, patches/fex/0031; original kept here as UPSTREAM-metalsharp-fex-0031.patch). He did most of the FEX work in that repo (Cameron, Nov 22).

**AGPL-3.0**: MetalSharp-Wine is AGPL; this is his code adapted (same logic, wrapped in our switch, fitted to our newer FEX with AcidTestFlags). A build carrying it must post its source (we already post source zips). Marked in REVIEW.md.

Patch: `intel-flags-1.patch` (paths `FEX/...`). Base: **0.2.87 source**. FEXCore only, 4 files.
Switch (OFF by default, because it adds a few IR ops to every variable shift and changes codegen for every game). Turn it on in the Battle.net config:

```
env.MADEIRA_FEX_INTEL_FLAGS = 1
```

Status: WRITTEN Nov 22. NOT compiled, NOT device-tested.

## Why

Overwatch's loader fails a check at the same spot every run with identical hash-like register values (0.2.87 assert-dump: rax=0x52f34334 rbx=0x804feac3 rsi=0x50f39f8f rdi=0xd84f5ada), i.e. a deterministic mismatch. His patch message: real Intel hardware and Rosetta 2 leave "undefined" flags in a fixed state and "protected code that hashes pushfq results depends on that"; FEX leaves them in whatever state is cheapest. Unproven for our wall; it is the kind of difference that gives a deterministic wrong hash.

## What changes with the switch on (all from his patch)

- AF cleared after logical ops, TEST, the xor-zero idiom, AND-with-flags, immediate and variable shifts (unless the masked count is 0), BEXTR/BLSI/BLSMSK/BLSR/BZHI, BSF/BSR, LZCNT/TZCNT.
- PF = parity of the result (source for BSF/BSR) where it was undefined.
- MUL/IMUL: SF, ZF, AF, PF cleared.
- Shift-left OF for counts other than 1: MSB(result) ^ CF (immediate counts in the frontend, variable counts in the JIT's ShiftFlags).
With the switch off the code paths are the old ones (InvalidateAF / InvalidatePF_AF / old OF).

## Notes

- If FEX's on-disk code cache is used, code compiled with one setting is reused with the other; switch it only between clean runs.
- Test together with the other OW2 config lines (multiblock off, hypervisor bit hidden, CPUID frequency).
