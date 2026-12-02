# REVIEW: fex-partial-size (partial-size.patch)

Reviewed 2026-11-21 against upstream FEX main Frontend.cpp (a/ vs b/), OpcodeDispatcher.cpp, Core.cpp.

## Verdict: PASS (non-blocking notes below; still needs a compile + device run, as the README says)

## Findings

1. **InstructionSize is the first unreadable offset: correct.** ReadByte returns 0 without incrementing when
   PeekByte fails, so every later read keeps probing the same address and fails again. Nothing reads past it.
   ReadData calls CheckRangeExecutable, which returns -(readable bytes) on a partial range (`-(Size - RemainingSize)`).
   SkipBytes(abs(...)) then adds only the readable part (the assertions build gets the same count from its ReadByte
   loop). PeekByte never sets the flag. So when HitNonExecutableRange is set and InstructionSize < 15,
   PC + InstructionSize is exactly the first non-executable byte. One edge: the address-wraparound branch returns
   -(wrapped bytes), meaning the unreadable count, not the readable count. That is an upstream inconsistency and can
   only happen at the very top of the 64-bit address space, which user code can't reach. Ignore it.

2. **Downstream use of InstSize: no new harm.** The patch only steers instructions into the PARTIAL_DECODE_INST path,
   which upstream already takes whenever decoding completes on substituted zeros. Your own logs show that path in use
   (`PartialDecode ... 141C5CFFA` -> `AV EXEC of 141C5D000`).
   - Fault: NoExecOrPartialOp uses GetRelocatedPC(Op, 0) = PC + InstSize as the fault address. BreakOp stores
     RIP = GetRelocatedPC(Op, -InstSize) = PC. So si_addr = first unreadable byte and RIP = instruction start, which
     matches hardware (CR2).
   - Core.cpp: the invalid/partial instruction is emitted only when it is the first instruction in the block
     (`!BlockInstructionsLength`). It never adds to BlockInstructionsLength, and the block exits via
     NeedsBlockEnd to Entry + BlockInstructionsLength (the partial instruction's PC). FinishOp(PC + InstSize) is not
     reached because of the break. Nothing treats the instruction as a full InstSize-byte instruction to run past.
   - SMC_FULL / ForceFullSMCDetection: crc32 and ValidateCode cover InstSize bytes. Those bytes were confirmed
     executable/readable, so the host read is safe. Covering them is actually better than 0 bytes: if the decrypt
     handler rewrites them, the block is invalidated.
   - Frontend: BlockIt->Size, OpEndAddress and DecodedMaxAddress grow by InstSize. That only widens the tracked code
     range (more invalidation coverage). CodePages already includes both pages via OpMaxPage. The non-entry
     multiblock rollback and the `OpEndAddress > NextBlockStartAddress` break behave the same as for the existing
     PARTIAL path, so nothing here is new.

3. **MAX_INST_SIZE guard: correct.** The only place the flag is set without an unreadable byte is ReadByte at
   InstructionSize == MAX_INST_SIZE (15). `InstructionSize < MAX_INST_SIZE` excludes it, so that case stays
   NOEXEC as before. Any case where ReadData/SkipBytes pushes InstructionSize past 15 is also excluded. The
   `InstructionSize > 0` check keeps a true fetch fault at PC as NOEXEC. Reads at the 15-byte limit hit an
   unreadable byte at offset 15 only by coincidence, and staying conservative there is fine.

4. **Compile and threading: OK, with nits.**
   - getenv: `<cstdlib>` is added, and an unqualified getenv resolves on Apple libc and glibc. Fine.
   - `<atomic>` is added. A function-local `static std::atomic<uint32_t> {0}` and `static int = -1` are both
     constant-initialized, so there is no __cxa_guard and no TLS. Neither is thread_local, which is OK for xtajit64.
   - Nit: `static int PartialSizeMode` is read and written from several JIT threads. That is formally a data race
     (UB), though harmless in practice because every thread stores the same value. `<atomic>` is already
     included, so `static std::atomic<int>` with relaxed load/store costs nothing and removes the race. Optional.
   - EFmt types: N is uint32_t `{}`, PC is uint64 `{:#x}`, InstructionSize is an integer (fmt prints even uint8_t as
     a number), and PC + InstructionSize is `{:#x}`. All valid. Assigning InstructionSize (< 15) to the uint8_t
     InstSize does not narrow.
   - FEX_IOS_HOST must be defined in our tree; I couldn't check that here. The hunk context matches upstream around
     line 1126, but refresh it against our tree.
   - getenv on every miss: it is read once (PartialSizeMode >= 0 afterwards). Fine.

5. **README "not seen in our logs": sound as far as it goes, but weak evidence.**
   - Without the patch, the bug shows up as `NoExec instruction in entry block: X` with X within 14 bytes of a page
     end. Grepping for that is the right test, and 0 hits in 4 logs supports "not hit".
   - However, the issue reports the hang about 2 min after launch. Our OW2 runs die earlier from the
     segv-loop-thread problem, so they may never reach the loader stage that triggers it. Absence in those logs
     does not show the bug can't happen. It only shows it hasn't been reached yet.
   - The path also needs a decoder early bail (an error return before InstSize is set) on a substituted zero, which
     is rarer than the common page-edge case the logs show.
   - So "latent, unproven" is the correct label. Keep the patch (it's low risk, has an off switch, and matches
     hardware), and recheck the logs once segv-loop-thread is fixed and runs last past about 2 min.
     `[partial-size] #N` lines will then show directly whether it fires.

## Second review (Claude API, Nov 28 2026)
Independent pass by claude-opus-5-5 (adaptive thinking) from the patch, README/REVIEW and excerpts of the 0.2.180 source. It had no compiler and no device, so 'unproven' means not shown by the text it saw. Its source excerpts were incomplete for Wine/FEX/build files, so 'applies' claims are replaced by the real `patch --dry-run` result below.
Apply check (patch --dry-run on merged 0.2.180 tree): partial-size.patch: FAIL:  can't find file to patch at input line 4
Apply check inconclusive: patch path root differs from the tree (pb/, build/ or app/ prefix); the laptop apply-all test decides.
Verdict: FIX_FIRST; off switch: present.
- process item: There is no proof the patch applies to 0.2.180. The target file is missing from the 0.2.180 excerpts, and the hunk was written against upstream FEX main, not our tree. The '~line 1126' location comes from another thread, not from an excerpt.
- process item: The config catalog entry is missing. The README asks for a catalog regeneration, but the patch contains no catalog change.
- process item: The fix is default ON in the shared FEX decoder for every game, including the golden BO3 and OW2. The bug is admittedly unseen in our logs, and the patch has not been compiled or device-tested. That does not meet 'default safe for other games' without at least a BO3/OW2 no-regression run.
- note: New downstream path is unverified: before this patch, PARTIAL_DECODE_INST was only returned for fully decoded instructions. Now it is also returned when the decoder bailed out early ('makes the decoder bail out early, InstSize is still 0'), so other DecodeInst fields (TableInfo, Flags, operands) may be partial or stale. The author's review claims only InstSize and PC are consumed (NoExecOrPartialO
- note: The InstructionSize semantics (first unreadable offset, MAX_INST_SIZE guard) rest entirely on the author's reading of ReadByte/ReadData/CheckRangeExecutable, which is not in the excerpts, so it is unproven here. The guard itself is sound as written: 'InstructionSize > 0 && InstructionSize < MAX_INST_SIZE'.
- note: Data race: 'static int PartialSizeMode = -1;' is read and written by several JIT threads without synchronisation. Every thread stores the same value, but it is formally UB. Use 'static std::atomic<int>' with relaxed load/store (<atomic> is already included).
- note: Off-switch parsing is narrow: '(Opt && Opt[0] == '0') ? 0 : 1' means values like 'off' or 'false' leave the fix ON. Document that only 0 disables it, or match the parsing used by the other MADEIRA_FEX_* switches.
- note: Missing test: no host or unit test covers the page-edge early-bail case. At minimum, add a log-grep acceptance check: a `[partial-size] #N` line whose 'partial fault at' address is page-aligned.
- note: Credit is adequate: the code is the team's own, inspired by MIT FEX issue #6141, which is credited in the comment ('Idea from FEX-Emu/FEX issue #6141 ... MIT; our own code'). No licence notice is needed because no code was copied.
- conflict: None of the listed queued patches touches Frontend.cpp (file-level). However, the conflict table is truncated, and this patch has no row in it. Add it so the laptop apply-all test includes it.
- conflict: Behavioural overlap with fh6-smc-block (FEX Core.cpp, SMC handling): this patch makes crc32/ValidateCode cover InstSize bytes for these blocks (per the author's review). Test the two together if both are ever enabled.
- conflict: Same-game interplay with segv-loop-thread (the OW2 fault-loop fix, a separate patch) and tf-syscall-l1 / l1-null-guard (stacked on the BO3/OW2 FEX path). There is no shared hunk, but all of them change OW2 fault and loop behaviour. A/B them separately so a regression can be attributed.
