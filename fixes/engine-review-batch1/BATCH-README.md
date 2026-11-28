# Engine review fix list (Nov 28 2026), SPECS ONLY, no code yet

From the full engine review of 0.2.180: page https://claude.ai/artifact/J1XRwgxzq4MV4Eww2F7aHi, reader reports in
/mnt/project-files/plans/engine-review-2026-11-28/parts/. Nothing here is written or compiled. Each item needs an owner
to write it (with an off switch where it changes behaviour), then laptop compile + second review (REVIEW.md), per WORKFLOW.md.
Ranked: reported games first. "Checked" = the coordinator of the review re-read the cited lines himself.

1. build/ntdll-unix/build.sh: exit 1 when FAILED > 0 and clean obj/ first (today a failed compile ships the old .o: lines 62-65, 320-338). Checked. No off switch needed (build only). Same pattern: build/dxmt-ios/build.sh:368 `ar r`, build/wineserver build.sh stale archive (part6).
2. build/fex-patches/apply.sh: check each patch individually instead of "everything below the highest applied number is applied" (apply.sh:31-40); renumber queued FEX patches that reuse 0005-0008 (part1).
3. server_ios.c ios_fd_cache: reuse slots with in_use == 0 (5403-5412; count never shrinks). Checked. Same fix for loader_ios.c:318 process identity (release on 64-bit exit), loader_ios.c ~3175 keyed-event table, virtual_ios.c:5051 hold-release table (remove in ios_jit_reclaim_process), virtual_ios.c:34021 lowalloc table. tModLoader / long Dock sessions. Off switch: env.MADEIRA_SLOT_REUSE = 0.
4. StikJITHelper.swift:638-640: on "could NOT widen", run the ml1097 vm_region/dladdr occupant probe at exeWinBase+exeWinSize and log the first blocker (log only). P4G, Civ VII, CS2, Requiem.
5. virtual_ios.c ios_pool_alloc_range_ex (3097-3147): do not nanosleep while virtual_mutex is held (return "not now" / cap at ~200 ms when called under the lock). Checked. Off switch: env.MADEIRA_POOL_GRACE_WAIT = 1 restores the old wait.
6. FEX ARM64EC/Module.cpp BTCpu64ThreadTerm (3833-3893): port WOW64 ml1200 early return for !Self on iOS unless MADEIRA_REAL_SUSPEND. Off switch: env.MADEIRA_EC_TERM_KEEP = 0.
7. dxmt/src/d3d9/d3d9_texture_mem.hpp:24-25: stop halving on unified memory (DXGI already reports full, ml1042) and add a floor. Checked. Battlefront II A/B. Off switch: env.MADEIRA_D9_TEXMEM_HALF = 1.
8. Error paths that return success: virtual_ios.c 21251-21256 and 21258-21271 (anon RWX vm_remap / vm_protect failure -> release range, ENOMEM, -1); madeira-jit.js 272-284 (reject "Exx" replies, write 0 to x0 on failure; :327 size arg). Off switch for the C part: env.MADEIRA_RWX_FAIL_HONEST = 0.
9. Switch parsing: virtual_ios.c:27463 MADEIRA_WIDE_USER_VA and :41036 MADEIRA_NO_IMAGE_RETIRE (presence-only -> "1" only); :19870 MADEIRA_X64_RWX_PLAIN ("0"/"1"/auto); MadeiraConfig.swift:234-238 flag() ("off"/"no"/"false" = off; checked); remove dead `env.MADEIRA_LOCK_ORPHAN = stamped` from GameRecommendations lists (about 10).
10. Diagnostics to dprintf or off by default: [tls-probe] clear lines are ERR (hidden by MADEIRA_QUIET) at virtual_ios.c:31283 (Raft); warmer malloc_zone_check at >= 2400 MB footprint (virtual_ios.c ~1372, 1654); D3D12 ind-probe default 1 (madeira_d3d12.c:9649).
11. FEX WOW64: add IsHotSMCCodePage override (only ARM64EC has one, Module.cpp:1513; WOW64 enables hot pages at 1463). Checked. 32-bit games running stale code after 64 SMC faults.
12. DXMT dxmt_context.cpp:1774-1814: keep the clear when the next pass can't absorb it (gamesir-labs/dxmt 0ff0b5c723, LGPL, credit). Black or empty frames; BO2 text candidate.

Queue corrections (no code): see the "Queue fixes for the build thread" box on the page; sent to the build thread Nov 28.

## Queue corrections for plans/next-build-checklist.md (dry-run checked against 0.2.180)
- ALREADY IN 0.2.180, do not re-apply: d3d12-root-params-64 (madeira_d3d12.c:1273 MAD_ROOT_PARAM_MAX 64; the "exceeds the 32" text is static samplers), d3d12-resize-target, d3d12-swap-factory, FEX halves of halo-mcc-exit-ring / sigbus-diag / fo4-alias-table-1024 (fex-patches 0025-0027), outputdebugstring-wide-order, dxmt-gs-siv-instanceid, dxmt-upstream-v0.80, dxmt-viewkey-index, d3d9-draw-trace, d3d9-tex-trace, respawn-guard, ios-winedebug-env.
- ALREADY IN WINE 11.22: wine-waitonaddress-race (reverse applies clean), wine-msi-emu-custom-action ("Reversed (or previously applied)" on 8/8). Drop both rows.
- DROPPED BUT STILL APPLIES: jumbo-fit-pow2. Rename the folder so apply-all can't pull it in.
- NEEDS REBASE: fex-skip-reserve-track (stale ARM64EC context).
- ORDER: l1-null-guard-3 -> tf-syscall-l1 -> fex-playport-split-mono (path roots differ: a/FEX/... -p1 from Madeira root vs a/FEXCore/... --directory=FEX; playport adds stray .orig files). dxmt-d3d11-tex-trace -> dxmt-enqueue-setevent -> repo-backbuffer-probe-v2. Signal file: bo3-stp-sd-emul -> oversize-reserve-min-mb -> fh6-keep-jit-regs (no overlapping hunks). bo3-stp-sd-emul edits the sigbus-diag line already in the tree: do not stack it after a fresh sigbus-diag.
- DUPLICATE HUNK: pp-unix-fixes queue-mask (already handled, queue_ios.c:3197-3204).
- PAIR: arm64ec-acquire-release makes 11.22's WaitOnAddress fix atomic under ARM64EC (winnt.h:8467 picks plain loads when __x86_64__ is defined; inferred).
- BUILD SAFETY (checked): ntdll-unix build.sh ships old .o files after a failed compile (62-65, 320-338); FEX apply.sh trusts numbering (31-40) and queued FEX patches reuse 0005-0008.

## Batch 1 written (Nov 28 2026), items 1-12

All 12 patches apply together, in this order, on pristine 0.2.180 (patch -p1, offsets only, no fuzz, no rejects; checked in the container):
build-fail-stop, fex-apply-check, rwx-fail-honest, switch-parse-fixes, diag-quiet-defaults, pool-grace-no-sleep-locked, slot-reuse, exe-window-blocker-log, ec-thread-term-keep, wow64-hot-smc-check, d3d9-texmem-full, dxmt-keep-unabsorbed-clear.

Own folders (pending-prs/<name>/): build-fail-stop (1), fex-apply-check (2), exe-window-blocker-log (4), pool-grace-no-sleep-locked (5), ec-thread-term-keep (6), wow64-hot-smc-check (11).
Flat files in THIS folder (the mount refused mkdir from this session, Nov 28): <name>.patch, <name>.README.md, <name>.REVIEW.md for slot-reuse (3), d3d9-texmem-full (7), rwx-fail-honest (8), switch-parse-fixes (9), diag-quiet-defaults (10), dxmt-keep-unabsorbed-clear (12); plus slot-reuse.host-test.* (harness). Move them into their own folders when mkdir works.

New env keys (ConfigCatalog regen needed): MADEIRA_SLOT_REUSE, MADEIRA_POOL_GRACE_SKIP_LOCKED, MADEIRA_EC_TERM_KEEP, MADEIRA_WOW_HOT_SMC_CHECK, MADEIRA_D9_TEXMEM_FULL, MADEIRA_DXMT_KEEP_CLEAR, MADEIRA_RWX_FAIL_HONEST. All default on; "0" restores old behaviour.

Reviewer notes:
- Correction: MADEIRA_QUIET does NOT hide ERR lines (WineProcessBridge.m:2170-2178); the perf WINEDEBUG default hides only err:virtual (WineProcessBridge.m:2088). diag-quiet-defaults' tls-probe ERR->dprintf change is still harmless, but its "hidden" rationale is wrong for the seh channel.
- diag-quiet-defaults supersedes pending-prs/raft-tls-probe-clear-dprintf (README only, no patch).
- fex-apply-check proposes renumbering queued FEX patches: fex-cpu-count 0005->0028 (needs rebase), fex-repne-bsf-bsr 0006->0029, fex-wow-rax-zext 0007->0030, fex-skip-reserve-track 0008->0031 (needs rebase).
- switch-parse-fixes: innerspace-qt-gpu and la-noire-recommendation re-add the useless LOCK_ORPHAN=stamped line; drop that line if re-applied.
- pool-grace keeps the 4 s wait for bump-short requests (judgement call; check).
- ec-thread-term-keep pins a kept thread's code buffer (memory cost by design).
- Not yet covered: fex-ios/build.sh never calls apply.sh (part1); d3d12 device children hold no device ref (part8d).
