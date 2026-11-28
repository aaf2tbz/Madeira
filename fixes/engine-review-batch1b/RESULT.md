# RESULT: engine-review-batch1b

Checked on the Linux laptop against 0.2.180-og.

## All 12 together
On a pristine copy of 0.2.180, in CHECK.md's order (build-fail-stop, fex-apply-check, rwx-fail-honest, switch-parse-fixes, diag-quiet-defaults, pool-grace-no-sleep-locked, slot-reuse, exe-window-blocker-log, ec-thread-term-keep, wow64-hot-smc-check, d3d9-texmem-full, dxmt-keep-unabsorbed-clear): all apply with `patch -p1`, no fuzz, no rejects.
Compiled here: whole-app swiftc typecheck (only the old Squeeze iOS 17.5 error); DXMT d3d9_device.cpp and dxmt_context.cpp and madeira_d3d12.c syntax-only with arm64ec clang (same warnings as unpatched, no errors).
NOT compiled: build/ntdll-unix/*_ios.c (needs wine/build-macos/include/config.h from a Mac configure; not on the laptop) and FEX (generated headers missing). For those I checked by reading that every function, variable and macro the patches use exists in the tree.
Note for anyone repeating this on Linux: do NOT regenerate ConfigCatalog.generated.swift here; gen-config-catalog.py on Linux wrote only 395 of 1199 entries and broke check-game-recommendations. I restored the shipped catalog.

## slot-reuse — Compile: PASS (host harness). Review: PASS
Cut the patched server_ios.c / virtual_ios.c / loader_ios.c pieces into host-test-RUN.txt's harness and ran it:
- gcc -O2: "all checks passed (0 failures)". fd-cache high-water 1 (sequential), 12 of 64 with 8 threads x 20000 processes; hold-release, lowalloc, proc-ident, keyed-event all reused.
- MADEIRA_SLOT_REUSE=0: shows the old bug: fd-cache full at 64, 136 processes got the fallback and 135 saw another process's fd for their handle; 68 hold-release refusals, 76 lowalloc refusals, keyed event evicted.
- ASan+UBSan: 0 failures, no reports. TSan (setarch -R): 0 check failures, 13 warnings, all on ios_fd_cache_count from lines unchanged since 0.2.180 (as REVIEW.md says).

## d3d9-texmem-full — Compile: PASS (d3d9_device.cpp syntax). Host test check-d3d9-texmem.py: PASS (run with clang as c++ and without its -fsanitize flags: the laptop has no g++ and no ASan runtime for clang). Review: PASS, BEHAVIOUR CHANGE
D3D9 now reports the WHOLE texture budget on unified memory (was half) with a 64 MB floor. Battlefront II and every D3D9 game sees about twice the available texture memory: may load higher detail and use more RAM. Off: MADEIRA_D9_TEXMEM_FULL=0 (README says MADEIRA_D9_TEXMEM_HALF=1: check which name the code reads before writing it in a list).

## rwx-fail-honest — Compile: not possible here (ntdll unix; JS not run, no node). Review: PASS
virtual_ios.c: a failed vm_remap gives the pool range back (ios_pool_unalloc_range; names checked: ios_pool_free_put, ios_pool_range_clean, ios_jit_current_peb) and fails with ENOMEM; a failed vm_protect(R+X) fails too and keeps the range until exit. madeira-jit.js: "Exx" GDB errors and empty prepare replies now give x0 = 0; unknown x16 -> 0; prepare_memory_region size fixed to x1. BEHAVIOUR CHANGE: callers that used to "succeed" on a broken mapping now see a failure (correct, but a game that limped on may now report out of memory). Off (C part): MADEIRA_RWX_FAIL_HONEST=0; the JS part has no switch.

## switch-parse-fixes — Compile: PASS (typecheck); ntdll part not compiled. Host test check-game-recommendations.py: PASS. Review: PASS
- MADEIRA_WIDE_USER_VA / MADEIRA_NO_IMAGE_RETIRE: now only "1" turns them on (before, "0" turned them on too). MADEIRA_X64_RWX_PLAIN: "1"/"0"/else auto.
- MadeiraConfig.flag: "off", "no", "false" (any case) now mean off. Behaviour change for anyone who wrote those words (they used to mean ON).
- LOCK_ORPHAN = stamped removed from 16 lists: confirmed useless, wine/dlls/ntdll/unix/sync.c:5138 only tests for "0". So yes: innerspace-qt-gpu and la-noire-recommendation should drop the line too.

## diag-quiet-defaults — Compile: madeira_d3d12.c syntax PASS; ntdll not compiled. Host test check-lean-diag.py: PASS. Review: PASS WITH NOTES, BEHAVIOUR CHANGES
- madeira-d3d12 ind-probe default 1 -> 0: no [probe] lines and no forced render-pass ends unless ind-probe = 1. gen-config-catalog.py says so, but ConfigCatalog.generated.swift is not regenerated in the patch: regenerate it on the Mac (not on Linux, see above), or Settings shows the old default.
- Warmer lean from a 2400 MB footprint when MADEIRA_LEAN_DIAG is unset (MADEIRA_LEAN_DIAG=0 keeps it full).
- [tls-probe] clear: ERR -> dprintf. Supersedes raft-tls-probe-clear-dprintf. As I noted there: the probe is ON by default (up to 256 lines per process), so this makes logs LOUDER, not quieter. Consider default-off after the Raft row.

## dxmt-keep-unabsorbed-clear — Compile: PASS (dxmt_context.cpp syntax). Review: PASS, BEHAVIOUR CHANGE
A clear the next pass can't absorb now becomes its own encoder instead of being dropped (gamesir-labs/dxmt 0ff0b5c723, credit kept). One more render pass in that case; fixes frames that lost a clear. Off: MADEIRA_DXMT_KEEP_CLEAR=0.

## Collisions
Applied after all of them in my apply-all test is the next step; within these 12 none collide, and in virtual_ios.c / madeira_d3d12.c they sit away from pool-reserve, oversize-reserve-min-mb, pp-unix-fixes, d3d12-residency-noop, cyberpunk-newbuffer-probe and d3d12-dual-source-mrt hunks (checked by line ranges only).

## Checked: the d3d9 code reads MADEIRA_D9_TEXMEM_FULL (=0 is the off switch); BATCH-README's MADEIRA_D9_TEXMEM_HALF is only out of date.
