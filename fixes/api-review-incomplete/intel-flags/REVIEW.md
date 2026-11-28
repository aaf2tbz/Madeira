# REVIEW (intel-flags-1)

License: AGPL-3.0 (ported from BOR1NG's MetalSharp-Wine FEX patch 0031, credit https://github.com/aaf2tbz)

**Verdict: OK TO BUILD** (no must-fixes; two should-fixes below, neither blocks a test build)

Reviewed: `intel-flags-1.patch` against `UPSTREAM-metalsharp-fex-0031.patch` and the applied tree (s087fex, base 0.2.87). The working-tree diff matches `intel-flags-1.patch` line for line. Not compiled: the tree has no CodeEmitter sources, so the emitter signatures were checked against existing call sites only.

## Must-fix

None.

## Should-fix

1. **JIT/ALUOps.cpp:650-671. With the switch off, the code is equivalent but not byte-identical.** The `mvn TMP1, CFWord` (InvertCF) now always comes after the OF `eor TMP3, Src1, Dst`. The old code emitted it before. The result is the same, because the off-path eor reads only Src1 and Dst and never TMP1. But this is the only place where the "switch off = old code" claim in the README does not hold literally. Fix: when `!MadeiraIntelFlagsJIT()`, emit the mvn before the OF block as before, and move it after the OF block only when the switch is on. Or reword the README to say "semantically identical".
2. **Flags.cpp:416-418 and 441-443 (MUL/UMUL ZF=0).** This is correct but costs extra code. See the ZF section below. Optional cleanup, not required.

## (1) Switch off: generated code vs old

Checked every site.
- `ZeroAF()` and `UndefPF_ZeroAF()` fall back to `InvalidateAF()` / `InvalidatePF_AF()`. So TEST (cpp:1034), BEXTR/BLSI/BLSMSK/BLSR/BZHI (cpp:1781/1803/1818/1845/1904), ANDWITHFLAGS (cpp:5012) and the shift immediates (Flags.cpp:482/511/528) emit exactly the old IR.
- The xor-zero idiom (cpp:4922-4928) and CalculateFlags_Logical (Flags.cpp:447-453) keep `InvalidateAF` before PF when off. The reorder only happens when on. Identical.
- HandleShift (h:2412-2417): the off branch is the old body verbatim. OldPF is read before the branch, as before. Identical.
- MUL/UMUL, BSF/BSR, ZCNT and the ShiftLeftImmediate OF `else if`: each is guarded. Identical.
- JIT ShiftFlags: see should-fix 1 (instruction order only).

## (2) Switch on: semantics vs upstream

Every upstream site is ported, and no other site was added. AcidTestFlags calls are kept after the new code. They only act in the debug acid mode, where they win, which is fine.
- **BLSMSK (cpp:1818):** `UndefPF_ZeroAF(Result)` runs before `SetNZ_ZeroCV(Size, Result)`. SetNZ_ZeroCV defaults to SetPF=false, so it does not write PF: PF of Result is **kept**, and AF stays zero. The same holds for BZHI (cpp:1904). This matches upstream.
- **ZeroAF after the final PF write:** verified at every site. TEST covers both PF paths (SetNZP_ZeroCV, or CalculatePF + SetNZ_ZeroCV without PF). Logical calls it after SetNZP_ZeroCV. In xor-zero it comes after CalculatePF(SubWithFlags). ANDWITHFLAGS, the shift immediates, BMI, BSF/BSR and ZCNT all call it after CalculatePF. Nothing writes PF after it.
- BSF/BSR use the parity of Src. Src has upper garbage, but only the low 8 bits are used, so this is fine.
- MUL/UMUL: ZeroPF_AF plus ZF=0. SF is already 0 in both CondSubNZCV outcomes (nZCv / nzcV). This matches upstream.

## (3) The AF trick and SetRFLAG on ZF

- How this tree stores the flags: PF_AS_GREG holds the raw result, and parity is computed when it is read. AF_AS_GREG holds a word whose bit 4 XOR PF[4] is AF (LoadAF, Flags.cpp ~186-196: `Bfe(1,4, AF ^ PF)`). `ZeroAF` stores AF = PF raw, so the read gives (PF^PF)[4] = 0. **Correct.** ZeroPF_AF gives PF raw 1 (parity odd, so PF=0) and AF 0, so AF reads as 0.
- HandleShift (h:2424-2431): NonZero4 = ((count&mask)+63)>>2 & 0x10. For count 0, 63>>2 = 15, so bit 4 = 0. For counts 1..63, the sum is 64..126 and >>2 gives 16..31, so bit 4 = 1. **Correct.** If count = 0, then AF = OldAF and ShiftFlags passes PF through as OldPF, so AF and PF are unchanged. If count != 0, then AF[4] = NewPF[4], so AF reads 0. None of the added ops (And/Lshr/Add/Xor) write NZCV, so the live NZCV from ShiftFlags survives. HandleNZCV_RMW → CalculateDeferredFlags only flushes NZCV (Flags.cpp:254) and never touches PF or AF, so reading OldAF before it is safe.
- **SetRFLAG<ZF>(Constant(0)) after _CondSubNZCV:** this works in this tree. `SetRFLAG` → `IsNZCV(ZF)` → `InsertNZCV` (h:1812). HandleNZCVWrite left NZCVDirty=false, so PreferRmif is true. With FlagM it emits `rmif` of 0 into Z; without FlagM it emits `mrs`/`bfi` and marks NZCV dirty. CFInverted is not affected: the flag is ZF, not CF. Optional cleanup: avoid the extra op by producing nzCv directly, for example by comparing a register that is known to be nonzero in the conditional compare.

## (4) JIT ShiftFlags (ALUOps.cpp:595-700)

- **Size >= 32:** CFWord = TMP1 = Src1 >> (-count), so CF = CFWord[0]. `eor(EmitSize, TMP3, Dst, CFWord, LSL, TopBit)` gives TMP3[TopBit] = MSB(Dst) ^ CF. TopBit is 31 or 63, which is valid for the size. The `and_ TMP1` used for the cbz is dead by this point.
- **Size 8/16:** CFWord = Dst.X() and CFBit = N. `eor(i64, TMP3, Dst, Dst, LSR 1)` gives TMP3[N-1] = Dst[N-1] ^ Dst[N] = MSB ^ CF. Upper garbage in Src1 (SHLOp loads it with AllowUpperGarbage) only reaches bits above N, which are never read.
- The OF is computed before `mvn`, so it uses the true CF. The mvn writes TMP1 from CFWord, which is either TMP1 itself or Dst. TMP3 is not touched afterwards. Neither TMP1 nor TMP3 can alias Dst, Src1 or Src2, because those are RA registers.
- FlagM path: `rmif(TMP3, N-1, V)` works. Non-FlagM path: `lsr(EmitSize, TMP3, N-1)` + `bfi` works, and TMP2 holds NZCV. Both paths work for both CF layouts.
- Note: SHLD by CL also goes through this LSL path, so it now gets MSB^CF for counts > 1. SHLD by immediate does not (see 6). This is inherited from upstream and is consistent with Intel for the variable form.

## (5) Compile

- `getenv`: OpcodeDispatcher.h already includes `<cstdlib>` (h:24) and uses the same pattern for MADEIRA_FEX_MOFFS_MARK (h:258). ALUOps.cpp adds `<cstdlib>`.
- A static member function with a function-local static, defined in the class body, is implicitly inline, so there is one instance per process. OK.
- `ZeroAF` and `UndefPF_ZeroAF` reference members declared later (InvalidateAF, CalculatePF), which is legal inside a class body.
- The helpers exist with matching signatures. `Add(OpSize, Ref, uint64_t)` is used at cpp:2934. `_Lshr` and `_Lshl` take (OpSize, Ref, Ref), `_And` and `_Xor` take (OpSize, Ref, Ref), and `Constant(uint64_t)` exists.
- The `eor(Size, Reg, Reg, Reg, ShiftType, amt)` form is already used at ALUOps.cpp:359. Mixing XRegister and Register is already done at lsrv/lsr in the same function.
- The local `Size` in HandleShift does not shadow anything.
- Expected to compile. Still to be confirmed by a real build.

## (6) DoubleWide guard (Flags.cpp:489)

`else if (MadeiraIntelFlags() && !DoubleWide)` matches upstream `else if (!DoubleWide)`. So SHLD imm with count > 1 keeps OF = 0, as before. The formula would actually be valid for SHLD too, since Src1 = Dest there. Leaving it out follows upstream, so this needs no change. Other edge cases, all UB on x86 anyway:
- 8/16-bit SHL imm with count == N: OF = src bit 0 while FEX's CF = 0.
- Counts > N give OF = 0.

## Not covered (same as upstream, informational)

- AAM/AAD (cpp:3025, 3040) still use InvalidateAF. They are 32-bit only.
- The BT family is named in the upstream commit message but has no code change in either patch.
- AcidTestFlags zeroes the AF raw value rather than AF itself. This is an existing FEX quirk, not part of this patch.

## Author: should-fix 1 applied (Nov 22)
ShiftFlags (ALUOps.cpp): with the switch off, or for right shifts, the InvertCF `mvn` and the OF `eor` are now emitted in the original order, so switch-off code is byte-identical. Should-fix 2 (MUL/UMUL ZF via extra rmif) left as in upstream. Not re-reviewed.

## Second review (Claude API, Nov 28 2026)
Independent pass by claude-opus-5-5 (adaptive thinking) from the patch, README/REVIEW and excerpts of the 0.2.180 source. It had no compiler and no device, so 'unproven' means not shown by the text it saw. Its source excerpts were incomplete for Wine/FEX/build files, so 'applies' claims are replaced by the real `patch --dry-run` result below.
Apply check (patch --dry-run on merged 0.2.180 tree): UPSTREAM-metalsharp-fex-0031.patch: FAIL:  can't find file to patch at input line 23 | can't find file to patch at input line 66 | can't find file to patch at input line 182 | can't find file to patch at input line 226; intel-flags-1.patch: FAIL: already applied/reversed 
Verdict: INCOMPLETE (model ran out of output tokens; partial text below, unverified).
```json
{
  "verdict": "FIX_FIRST",
  "applies_to_0_2_180": "unproven",
  "off_switch": "present",
  "blockers": [
    {
      "what": "The patch has never been compiled. The author also could not compile-check the emitter calls. New IR builder calls are therefore unverified, both in signature and in existence: Add(OpSize, Ref, int), Constant(), _Lshl, _Lshr, and the JIT eor(..., ShiftType::LSR/LSL, imm) forms.",
      "evidence": "README: \"Status: WRITTEN Nov 22. NOT compiled, NOT device-tested.\" / REVIEW: \"Not compiled: the tree has no CodeEmitter sources, so the emitter signatures were checked against existing call sites only.\"",
      "fix": "Build FEXCore for ARM64EC on the laptop against a clean 0.2.180 tree before queueing."
    },
    {
      "what": "The patch is based on 0.2.87, and none of the 4 target files appear in the 0.2.180 excerpts. The context lines and helpers it relies on cannot be checked: AcidTestFlags, the AF = AF[4]^PF[4] storage, HandleShift's shape, and ShiftFlags' CFBit/CFWord layout. FEX moved between 0.2.87 and 0.2.180. Line offsets already differ from upstream, for example upstream TESTOp is at @@ -1030 and ours is at @@ -1031.",
      "evidence": "README: \"Base: **0.2.87 source**.\" / excerpts: \"FEX/FEXCore/Source/Interface/Core/OpcodeDispatcher.h: NOT FOUND in 0.2.180 source\"",
      "fix": "Rebase to 0.2.180 and run the laptop apply-all test. Re-verify against 0.2.180 that LoadAF still computes Bfe(1,4, AF ^ PF). ZeroAF's correctness depends entirely on it: \"AF reads as AF[4] ^ PF[4], so copying PF's raw value zeroes it.\""
    },
    {
      "what": "The new config key has no ConfigCatalog entry. The queue requires one for comparable FEX switches.",
      "evidence": "Patch only defines getenv(\"MADEIRA_FEX_INTEL_FLAGS\"). The checklist, for the sibling FEX patch tf-syscall-l1, says: \"needs ConfigCatalog entry\".",
      "fix": "Add an env.MADEIRA_FEX_INTEL_FLAGS catalog entry (default 0, description, 'switch only between clean runs' warning) and run the duplicate-key check."
    },
    {
      "what": "The patch brings AGPL-3.0 code into FEXCore. Credit exists only in code comments and the README. No notices/licence row in the app is added or proven.",
      "evidence": "README: \"**AGPL-3.0**: MetalSharp-Wine is AGPL; this is his code adapted ... A build carrying it must post its source\"",
      "fix": "Add a third-party notices row (BOR1NG/MetalSharp-Wine, AGPL-3.0, patch 0031). Get an owner sign-off that the
