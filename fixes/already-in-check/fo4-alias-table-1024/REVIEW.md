# REVIEW (second pass, fresh reviewer, Nov 26)
VERDICT: OK, no bug found in the patch.
Touched: FEX/Source/Windows/ARM64EC/IosJitAlias.cpp, Module.S (line 511 mask 0x3ff), Module.cpp.
Checked: all Module.S table loops bounded by IosAliasCount, 32-byte stride kept; 0x3ff valid immediate; off switch env.MADEIRA_ALIAS_TABLE_MAX = 256 restores old cap; log format args match; BSS 8 KB -> 32 KB.
Caveats: (1) a registration before ProcessInit reads the env var uses the default cap (unchecked that ProcessInit runs first). (2) Linear scans cost more with ~380 entries on a last-hit miss (perf risk, not correctness).
Other users: any game loading >256 images; multi-process games (GTA V Enhanced, Battle.net).
Must not break: 32-byte stride, mask >= kMaxEntries-1, sub-floor table separate, Size published last.
Golden games to run: Fallout NV (record launch mode), Undertale, Silksong, 7 Days to Die, RimWorld, Just Cause 2, plus Fallout 4, DRG dx11/dx12, GTA V Enhanced.

## Second review (Claude API, Nov 28 2026)
Independent pass by claude-opus-5-5 (adaptive thinking) from the patch, README/REVIEW and excerpts of the 0.2.180 source. It had no compiler and no device, so 'unproven' means not shown by the text it saw. Its source excerpts were incomplete for Wine/FEX/build files, so 'applies' claims are replaced by the real `patch --dry-run` result below.
Apply check (patch --dry-run on merged 0.2.180 tree): fo4-alias-table-1024.patch: FAIL: already applied/reversed 
**Likely ALREADY IN 0.2.180** (reverse-apply detected): confirm and drop from the queue.
Verdict: FIX_FIRST; off switch: present.
- process item: The patch adds a new config key, but no config catalog entry is added. The patch touches only IosJitAlias.cpp, Module.S and Module.cpp. Other queued FEX keys are required to carry a ConfigCatalog entry (see the tf-syscall-l1 row). Without one, users cannot discover the off switch, and the apply-all 
- note: Application to 0.2.180 is unproven. All three target files are reported 'NOT FOUND in 0.2.180 source', so no context line could be checked. The Module.cpp hunk context also depends on the earlier probe line already being present: 'last-refused-jit={:#x} jit-bounds=[{:#x},{:#x}) probe=fo4-alias-miss-probe'.
- note: The default changes for every game, not only Fallout 4: '+constexpr int kMaxEntries = 1024;' and '+volatile int IosAliasCap = kMaxEntries;'. The off switch is opt-in per game. Games that never reach 256 images are unaffected, since the cap check is only hit at the limit: '-  if (count >= kMaxEntries) {' / '+  if (count >= IosAliasCap) {'.
- note: For Black Ops 3 and Overwatch 2, it is unproven whether they ever hit 256. If they do, they will now register more images, which changes translation and lengthens the linear scans. BO3 is missing from both golden lists. Before shipping, run BO3 and OW2 and record the alias-table/refused values.
- note: Memory safety looks right from the patch. The mask range 0..1023 matches the array size, enforced by 'static_assert(kMaxEntries == 1024, "Module.S bounds IosAliasHot with `and #0x3ff`");'. Lowering the cap leaves array slots that are zeroed and unused, not out of bounds.
- note: The patch comment 'kMaxEntries must stay a power of two no larger than 1024' is misleading. The real constraint is array size >= mask+1, so a smaller array would read out of bounds. The static_assert enforces the correct rule, so this is cosmetic.
- note: The claim that 'all Module.S table loops bounded by IosAliasCount' is unproven. Only line 511 is visible. Before merging, grep Module.S and IosJitAlias.cpp for any other hard-coded 256, 0xff or kMaxEntries-sized buffers, such as stats or drain arrays.
- conflict: Module.cpp is also touched by halo-mcc-exit-ring, l1-null-guard and sigbus-diag (which must be applied together on the OW2/BO3 path) and by fh6-smc-block. This patch has hunks at @@ -125, @@ -1434 and @@ -1772 (in the ProcessInit getenv block near MADEIRA_EC_PFAF_KEEP). Line-level overlap is unprove
- conflict: Possible overlap with fh6-smc-block and tf-syscall-l1 if they add getenv lines to the same ProcessInit block. This is unproven.
