# atomic-byte (181 Get Help thread, Nov 29 2026) — for build 182

**What:** FEXCore's unaligned/SMC atomic handlers (FEXCore/Source/Utils/ArchHelpers/Arm64.cpp) handle sizes 2/4/8 only ("8bit can't be unaligned"). On iOS they also run for writes into code pages Madeira maps RX (the SMC trap, ml657), where a BYTE atomic faults too and is declined.

**Proven (log line + code):**
- Project Zomboid (181 reports 2dec64ec/3ff7b870, Nov 29 19:09Z): `E 110 Unhandled JIT SIGBUS CASAL: PC: 0x1755412fc Instruction: 0x08ebfdc6`. 0x08ebfdc6 decodes to CASALB (size bits 00, Rs=w11, Rn=x14, Rt=w6). `DoCAS` returns nullopt for Size 1, so `HandleCASAL` returns false.
- SHINOBI (0a2dd203, 17:39Z): `E FC Unhandled JIT SIGBUS Atomic mem op 0x03: PC: 0x1797a5004 Instruction: 0x38e730c6`. 0x38e730c6 = LDSETALB (Rs=w7, Rn=x6, Rt=w6, op 3 = SET, which the 2/4/8 branches DO support); `HandleAtomicMemOp` has no Size==1 branch, so it returns false.

**Unproven:** that this alone makes either game run (the logs end at the decline; no retest yet). The two "Unhandled non-JIT atomic" games (Rocket League 4 reports, SHINOBI 3) log no instruction at all, so their instruction is UNKNOWN. This patch only (a) adds a `[atomic-byte] ... non-JIT decline` line naming pc/insn/prev/next (first 16, then every 1000th) and (b) widens the CAS test to CAS/CASA/CASL/CASAL (any size) in case it is one of those. Shared facts seen in both: write fault on a page Wine reports `vprot=0x25 ... READ-ONLY FOR WINDOWS TOO`, `[alloc-fail] ml814 ... status=c0000018 ... protect=0x40` just before. Cause of those: unproven.

**Changes (one file):** `DoCAS` byte branch (`__atomic_compare_exchange_n` on the writable alias; also completes ldaxrb/stlxrb CAS emulation `HandleCAS_NoAtomics`); `HandleAtomicMemOp` byte branch (ADD/CLR/EOR/SET/SWP, any ordering, result zero-extended); `IsCasInst`; non-JIT decline log. Log tag `[atomic-byte] rev=atomic-byte-1` (fix-markers marker).

**Off switch (no rebuild):** `env.MADEIRA_ATOMIC_BYTE = 0` in the game's config (byte branches and wider CAS test off; behaves as 181; the non-JIT log line still prints).

**Host checks:** `patch -p1 --dry-run` clean from FEX/ on the 0.2.180 source copy (FEX is not in the 181 copy; 28 patches in 181 vs 27 in 180, so the laptop must re-check). Decode of both instructions and the byte-op loop tested in a small host C++ program (CASAL mask matches 0x08ebfdc6, not 0x38e730c6; LDSETALB 0x10|0x81 -> mem 0x91, old 0x10 returned). NOT compiled in the real FEX build (no FEX headers/iOS toolchain here), NOT device-tested. Needs the laptop compile check.
**Apply order:** number 0028 may already be taken in 181; rename as needed. Touches only Arm64.cpp, not Module.cpp.
