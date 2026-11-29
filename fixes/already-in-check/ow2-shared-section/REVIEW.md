# REVIEW: ow2-shared-section (second review, Nov 17 2026)

**Verdict: PASS WITH NOTES.** OK for the next Battle.net test build. Not for 0.2.29.

Reviewer: a fresh agent (not the author). What I read: README.md, ow2-shared-section.patch, check-ow2-shared-section.py, handoffs/battlenet-ow2-pool-answer.md (Nov 17), WORKFLOW.md step 3, and source/test18 (an older tree) for virtual_ios.c and GameRecommendations.swift. The wine pin f55cdef7 and the code in c856b2aa are not in the source copy, so I could not check them.

## Files and paths touched
- app/Madeira/GameRecommendations.swift: Battle.net list v5 -> v6, plus one line `env.MADEIRA_SHARED_SECTION_EXEC = 1`.
- tests/host/check-game-recommendations.py and the new tests/host/check-ow2-shared-section.py.
- No C changes. The switch turns on an existing path in build/ntdll-unix/virtual_ios.c (mprotect_exec). That is a shared FEX/JIT and memory-pool path, so the golden games below must be run.

## Is the off switch real? Yes
- The switch is opt-in and only exactly "1" turns it on (test18 virtual_ios.c:19990-19991):
  `const char *s = getenv( "MADEIRA_SHARED_SECTION_EXEC" );` / `cached = (s && s[0] == '1' && !s[1]) ? 1 : 0;`
- When it is off, the function returns before doing anything (19985-20001): `if (!ios_shared_section_exec_enabled()) return 0;`. The source comment says: "Off (default): never called, byte for byte as before."
- The README names the switch, says how to turn it off (`= 0` in Battle.net's own config) and says what "off" does (the old pool copy). This meets WORKFLOW step 2.

## Will it fix the OW2 loader crash? Likely, but parts are unproven
PROVEN from the log, as quoted in the handoff (d6474f0f, lines 42305-42310):
- View A is replaced by a pool copy: "PRE-REMAP 0x7081450000+0x100000: 0 bytes nonzero — copied into pool".
- The jump lands in zeros: "alias [0x7081450000,0x7081550000) ... NEVER WRITTEN AT ALL", then c0000005 and "Overwatch_loader.dll failed to initialize".

PROVEN from code (test18):
- The section test runs in mprotect_exec (line 20122) before the ml634 pool copy (line 21053).
- It only clears the host exec bit: `unix_prot &= ~PROT_EXEC;`.
- Wine stores the section flags in the view, so the SEC_COMMIT/SEC_RESERVE test can match: `vprot |= sec_flags;` (28830).

UNPROVEN:
1. That OW2's section is pagefile-backed and not SEC_FILE. If it is file-backed, the switch does nothing and the crash stays the same. Next log: look for a "[guest-section] 0x7081450000+..." line.
2. That view B is the same section as view A.
3. That the extra check `if (!arm64ec_view || ...) return 0;` passes for Overwatch.exe. A "[map-exec-view]" line comes from signal_arm64ec.c, which suggests an ARM64EC process, but this is not shown directly.
4. That map-exec-view (wine c856b2aa) is enough to tell FEX the range is code. The source comment, and test18 GameRecommendations.swift:2120 for D2R, both say ntdll-xsec.dll is needed: "MADEIRA_SHARED_SECTION_EXEC (needs ntdll-xsec.dll (NTDLL_XSEC) to tell the emulator; not built here)". The README argues against this using "[map-exec-view] #1" for view A. That is plausible, but I could not see the wine pin here. The PC host check does assert the notify call is in the pin.
5. That the loader writes all of its code before FEX first translates view A. Writes through view B happen at a different address, so FEX's self-modifying-code tracking on A will probably not see later writes. If the loader patches code again after the first jump, FEX could run stale code. This is a new failure mode, not tested on a device.

## What could break in other Battle.net games (StarCraft Remastered)
- The setting covers the whole Battle.net session: Battle.net.exe, Agent.exe and every game they start, including StarCraft Remastered. Any executable view of a pagefile section in an ARM64EC/x64 process outside the 32-bit window skips the pool copy.
- The risk is bounded by code: images, file-backed sections, VPROT_ARM64EC, system views, ios_alloc_ec_code and the 32-bit window keep the old path (20002-20005). Most game and Chromium code comes from images or VirtualAlloc, so it should not be affected. The README says it did not check the Chromium/V8 claim in a log. UNPROVEN.
- If StarCraft Remastered or Battle.net breaks, check the log for "[guest-section]" lines in that process. If they appear and the process crashes, set `= 0` and retest (bisect by switch).
- Anti-cheat: two views of one section sharing pages is normal Windows behaviour. Nothing is bypassed (rule 9 OK).

## Golden games to run (2 launches each, 60 s or more)
- Battle.net launcher: it must stay up and its pages must draw text (keeps the v5 fix).
- StarCraft Remastered started from Play: it must keep working.
- Overwatch 2 (the target): look for "[guest-section]" and check there is no "ml634 PRE-REMAP" for 0x7081450000.
- Any golden game outside Battle.net is not affected (its list does not set the switch; the check script asserts `others == ['battleNet']`).

## Notes on the tests
- check-ow2-shared-section.py checks code structure by string search. It cannot prove runtime behaviour. Fine for a guard.
- check-config-catalog fails with or without this change, per the README. Not caused by this patch.

## Second review (Claude API, Nov 28 2026)
Independent pass by claude-opus-5-5 (adaptive thinking) from the patch, README/REVIEW and excerpts of the 0.2.180 source. It had no compiler and no device, so 'unproven' means not shown by the text it saw. Its source excerpts were incomplete for Wine/FEX/build files, so 'applies' claims are replaced by the real `patch --dry-run` result below.
Apply check (patch --dry-run on merged 0.2.180 tree): ow2-shared-section.patch: FAIL: already applied/reversed Hunk #1 FAILED at 1221. | Hunk #2 FAILED at 1237. | 2 out of 2 hunks FAILED | Hunk #1 FAILED at 114. | 1 out of 1 hunk FAILED
**Likely ALREADY IN 0.2.180** (reverse-apply detected): confirm and drop from the queue.
Verdict: PASS_WITH_NOTES; off switch: present.
- note: Apply status is unproven. The patch was built on a different base: 'Branch queue/ow2-shared-section (ea90e249 + ffc3af24) on test/bnet17 8719d7a3 (wine pin f55cdef7)'. The excerpts give 'app/Madeira/GameRecommendations.swift: NOT FOUND in 0.2.180 source', yet the patch edits an existing file ('index da1f88d4..f925e618'). The hunk context ('id: "battle-net", title: "Battle.net", version: 5,' and th
- note: This is a config-only change. It depends on C code that is not in the excerpts: ios_shared_section_exec_enabled / ios_guest_section_is_host_data in build/ntdll-unix/virtual_ios.c. The author's reviewer quoted it from 'source/test18 (an older tree)', not from 0.2.180. If the function is missing in the shipped tree, the env line does nothing (harmless). Its presence and its position before the ml634
- note: Off switch is present and opt-in. Evidence: '+        env.MADEIRA_SHARED_SECTION_EXEC = 1' appears only in the battleNet list, and the test asserts 'check('no other list turns it on', others == ['battleNet'])'. The README gives '= 0 in Battle.net's own config' as the off path. The exact-'1' parsing is quoted only from test18 ("s && s[0] == '1' && !s[1]"), so it is unproven for 0.2.180.
- note: Default for other games: no list except Battle.net sets the switch. Black Ops 3 is unaffected unless it is started inside a Battle.net session; that is unproven, since no BO3 launch path appears in the excerpts. Overwatch 2 is the target and is affected session-wide: 'Overwatch 2 is started by Battle.net in the same session, so the switch reaches it'. Battle.net.exe, Agent.exe and StarCraft Remast
- note: Fix mechanism is unproven. The source comment the author's reviewer quotes says FEX needs a DLL that is not built: 'needs ntdll-xsec.dll (NTDLL_XSEC) to tell the emulator; not built here'. The README relies instead on wine c856b2aa map-exec-view ('d6474f0f shows "[map-exec-view] #1" for view A'). The wine pin is not in the excerpts. Also unproven: that the section is SEC_COMMIT ('No NtCreateSectio
- note: New correctness risk (stale translated code). Code written through view B, at a different virtual address, may never trigger FEX self-modifying-code invalidation for view A. If the loader patches code after A is first translated, FEX may run stale blocks. This has not been tested on a device.
- conflict: Hand-merge needed in GameRecommendations.swift and tests/host/check-game-recommendations.py with cyberpunk-direct-start, grounded-direct-start, planet-crafter-wg64, subnautica2-engine-ini and ubisoft-farcry, which are already in the conflict table. ow2-shared-section is NOT listed in that table and 
- conflict: Runtime overlap with pool patches (pool-reserve, pool-split, oversize-reserve-min-mb, ubisoft-farcry pool 0002/0004/0012). This switch removes some views from the ml634 JIT-pool copy path that those patches size and place. It should be included in the Memory pool A/B for Battle.net and OW2.
- conflict: Runtime overlap with other virtual_ios.c and SMC work: upstream-615-ubisoft-split 0003 (MADEIRA_SELF_WRITE) and fh6-smc-block (MADEIRA_EC_SMC_BLOCK). Both change how guest code writes are tracked. Whether any of them edits mprotect_exec near ios_guest_section_is_host_data is unproven; check at line 
- conflict: OW2-path patches (l1-null-guard, tf-syscall-l1 'BO3/OW2', halo-mcc-exit-ring Module.cpp) target different OW2 failures. There is no same-problem duplicate, but they stack in the same OW2 test run, so bisect by switch if OW2 regresses.
