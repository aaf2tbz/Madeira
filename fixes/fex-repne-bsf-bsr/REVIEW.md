# Review (independent, not the author)

Date: Nov 21 2026. Patch: 0006-decoder-repne-bsf-bsr.patch.

## Verdict: APPROVE

No findings that need a change.

## Findings

1. X86Tables/SecondaryTables.cpp:457-463, ok. The REPNE table slots 0xB8..0xBF are still
   fully covered with no overlap: B8(1) B9(1) BA(1) BB(1) BC(1) BD(1) BE(2) = 8. The old
   {0xBB, 5} covered BB..BF; the new BB + BC + BD + BE(2) covers the same 5 slots.

2. Flags, ok. The new BSF/BSR entries use the same flags as the primary 0F BC/BD entries
   (SecondaryTables.cpp:233-234): FLAGS_MODRM | FLAGS_NO_PREFIX_ORDER | FLAGS_NO_OVERLAY66,
   so 66 still means 16-bit operand size and REX.W still works.

3. OpcodeDispatcher/SecondaryTables.h:204-205, ok. BSFOp/BSROp exist
   (OpcodeDispatcher.h:492-493). The dispatch table is not sorted (0xD0, 0xD6, 0xC2 already
   out of order), so the insert position does not matter.

4. F3 (REP) table, ok. TZCNT/LZCNT (SecondaryTables.cpp:376-377) are not touched.

5. README "nothing that worked before takes a new path", ok. Before, these bytes decoded as
   invalid and raised #UD. Real CPUs run them as BSF/BSR, so the new behaviour matches hardware.
   No off switch is reasonable here.

## What I checked

- Patch is byte-for-byte the same change as upstream 059a623 (minus the unit tests).
- `git apply --check` onto fa4ac2a (after 0005): applies. Result is identical to commit 67eaba6.

## Could not check

- A build (the consteval table generator would catch an overlap; I checked the counts by hand).
- A SecuROM game on device. Upstream says the game then stops at SecuROM error 8016, so this
  alone may not make such a game run.

## Second pass (Nov 21)

Reviewed: the new off switch MADEIRA_FEX_REPNE_BSF=0 (/tmp/c6 diff, which is the same as the
regenerated .patch). The chain 0005-0008 applies in order on 42dcc90 (checked).

### Verdict: APPROVE

1. Dispatch table types, ok. BSFRepNEOp / BSRRepNEOp are declared `void X(OpcodeArgs)`, public,
   next to BSFOp/BSROp (OpcodeDispatcher.h:494-496). That is the same member-pointer type as
   &OpDispatchBuilder::BSFOp, so the entries in OpDispatch_SecondaryRepNEModTables are fine.
   The decoder table (X86Tables) is unchanged from the first pass and still covers 0xB8..0xBF.

2. Off path vs the old behaviour, ok with one small difference. Before, the decoder returned
   INVALID_INST and Core.cpp:1367 emitted InvalidOp (SIGILL, TrapNumber 0, si_code 0). Now the
   off path emits UnimplementedOp (SIGILL, TrapNumber 6 = #UD, ILL_ILLOPN). On Windows both become
   EXCEPTION_ILLEGAL_INSTRUCTION (Source/Windows/Common/Exception.h:29, ARM64EC Module.cpp:996),
   and BreakOp sets RIP to the start of the instruction in both cases. So the guest sees the same
   exception. The differences are:
   - the old "Invalid or Unknown instruction" log line no longer appears with the switch off;
   - the old path ended the block before the bad instruction (the SMC note at Core.cpp:1349);
     now the #UD sits inside the block. That only matters if an earlier instruction in the same
     block rewrites these bytes, and SMC tracking still covers it.
   InvalidOp(Op) would match the old path exactly (TrapNumber 0) if you want byte-for-byte the
   same; UnimplementedOp is the more correct #UD. Either is fine. Optional nit, not a blocker.

3. getenv at JIT time, ok. The lambda runs on the first compile of such an instruction, on
   whichever thread compiles it. FEX's getenv reads the snapshot taken in InitCRTProcess (no
   locks, no TEB use), and the function-local static is thread-safe. This is the same pattern as
   MADEIRA_FEX_SEG64 (OpcodeDispatcher.cpp:440-446). A guest SetEnvironmentVariable later is not
   seen; game-config env is set before start, so that is fine.

4. Disk code cache, info. A compiled block keeps whichever setting it was built with. The
   DiskCache option is off by default (Config.json.in:191-197), so in practice it does not
   matter. The same is already true for SEG64.

Not built. Not run on device.

## Author response (Nov 21)
- Nit taken: the off path now calls InvalidOp, matching the old path exactly.

## Second review (Claude API, Nov 28 2026)
Independent pass by claude-opus-5-5 (adaptive thinking) from the patch, README/REVIEW and excerpts of the 0.2.180 source. It had no compiler and no device, so 'unproven' means not shown by the text it saw. Its source excerpts were incomplete for Wine/FEX/build files, so 'applies' claims are replaced by the real `patch --dry-run` result below.
Apply check (patch --dry-run on merged 0.2.180 tree): 0006-decoder-repne-bsf-bsr.patch: FAIL:  can't find file to patch at input line 28 | can't find file to patch at input line 67 | can't find file to patch at input line 81 | can't find file to patch at input line 94
Apply check inconclusive: patch path root differs from the tree (pb/, build/ or app/ prefix); the laptop apply-all test decides.
Verdict: FIX_FIRST; off switch: present.
- process item: The new env key has no config catalog entry. The queue treats a catalog entry as required for a new FEX env switch, and this patch adds neither a ConfigCatalog nor a gen-config-catalog.py hunk.
- note: Cannot verify the patch applies to 0.2.180. None of the four touched files were found in the excerpts: "FEXCore/Source/Interface/Core/OpcodeDispatcher.cpp: NOT FOUND in 0.2.180 source" (same for OpcodeDispatcher.h, OpcodeDispatcher/SecondaryTables.h, X86Tables/SecondaryTables.cpp). The FEX patches live in build/fex-patches/ and are applied to a separate FEX tree, so the laptop apply-all test must 
- note: The base tree is stated three different ways: README "Applies after 0005 on the 0.2.68 FEX tree", REVIEW "git apply --check onto fa4ac2a (after 0005)" and later "The chain 0005-0008 applies in order on 42dcc90". Confirm which FEX commit 0.2.180 actually uses.
- note: Decoder slot coverage checks out from the patch itself. Old "{0xBB, 5, ... TYPE_INVALID" is replaced by BB(1)+BC(1)+BD(1)+BE(2) = 5 slots. Hunk counts match: -454,10 +454,13, -3981,6 +3981,34 (28 added lines), +3 lines in the header, +2 lines in the dispatch table.
- note: Gratuitous whitespace-only change on the 0xB8 line adds context fragility: "-    {0xB8, 1, X86InstInfo{\"\",           TYPE_INVALID" / "+    {0xB8, 1, X86InstInfo{\"\",          TYPE_INVALID". Consider dropping it.
- note: Several claims rest only on the review, not on any excerpt, so they are unproven: that InvalidOp(OpcodeArgs) exists; that the flags match the primary 0F BC/BD entries ("SecondaryTables.cpp:233-234"); that getenv is usable at JIT time like MADEIRA_FEX_SEG64 ("OpcodeDispatcher.cpp:440-446"); and that function-local statics are thread-safe in this build.
- note: The final off path was changed after the second review and was not re-reviewed: "Author response (Nov 21) - Nit taken: the off path now calls InvalidOp". The change is small, but the off path still differs from the old one. Before, the decoder ended the block before the bad bytes; now InvalidOp is emitted inside the block (REVIEW second pass, item 2).
- conflict: The patch is numbered 0006 in build/fex-patches/, and the REVIEW references a "chain 0005-0008". Other queued FEX patches (fh6-smc-block in Core.cpp, l1-null-guard and fex-playport-split-mono in Dispatcher.cpp, tf-syscall-l1 stacked after l1-null-guard-3) also go into this series. Patch numbering an
- conflict: No listed queued patch is shown to touch OpcodeDispatcher.cpp/.h or the two SecondaryTables files. Whether tf-syscall-l1 or fh6-smc-block edit OpcodeDispatcher.cpp is unproven, so the laptop must check hunk overlap.
- conflict: Shares OpcodeDispatcher.cpp with the existing MADEIRA_FEX_SEG64 code ("same pattern as MADEIRA_FEX_SEG64 (OpcodeDispatcher.cpp:440-446)"). The hunks are far apart (around line 3981 versus 440), so no textual clash is expected.
