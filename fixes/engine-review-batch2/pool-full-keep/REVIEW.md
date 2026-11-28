# Self-review

- Read the finding in page/findings.json (E020) and in parts/part2-virtual-a.md:179-190. Checked every quoted line in pristine virtual_ios.c (see the README).
- Smallest change: two table sizes, behind one read-once switch. The macros IOS_POOL_LEDGER_MAX and IOS_POOL_FREE_MAX now call `ios_pool_table_cap()`, so no bound check had to be edited. The arrays use IOS_POOL_TABLE_SLOTS (4096). The host tests define their own IOS_POOL_*_MAX macros, so the functions they extract still build.
- Lost-bytes census on all four FULL paths: 3296 and 3400 (no log line before), 3483, and 14336. The RECLAIM total now counts only the bytes that were put.
- Overlap: I grepped every pending-prs/*/*.patch for IOS_POOL_FREE_MAX, IOS_POOL_LEDGER_MAX and the FULL strings. Only batch 1 rwx-fail-honest matches: it adds one more `ios_pool_free_put(..., IOS_POOL_FREE_MAX, ...)` call (its line 97), which now gets the 4096 cap too. The patch applies on that stack and its host-test results are the same as batch 1 alone. No other folder changes these lines. upstream-615-ubisoft-split 0004 touches the tail carves at 343 and 3781-5474, not these hunks. Batch 1 pool-grace-no-sleep-locked (3036-3167, 3656) and slot-reuse (14162) are near but separate.
- Applies cleanly to pristine 0.2.180: yes (`patch -p1 --dry-run`). On top of batch 1 (rwx-fail-honest, switch-parse-fixes, diag-quiet-defaults, pool-grace-no-sleep-locked, slot-reuse, applied in that order): yes, no fuzz, offsets of 35 and 119 lines. With iat-sync-snapshot applied before or after it: yes.
- Host check: I ran every tests/host/*.py that reads virtual_ios.c (89 scripts), on pristine and on pristine plus this patch. The results are the same: 63 pass, 26 fail, and those 26 fail on pristine too. Of the scripts that compile the code I changed, check-pool-placement and check-pool-low-images (gcc -Wall -Wextra -Werror, ASan/UBSan for placement) pass with the fixture line added. On batch 1 plus this patch the results equal batch 1 alone (57 pass, 32 fail). Batch 1 by itself breaks check-pool-placement (`ios_pool_grace_steps` implicit declaration), check-pool-low-images, check-pool-tail-for-head, check-image-reload, check-jit-mappings-2048 and check-monitor-cadence, so on that stack these two scripts do not test this patch.
- The new declarations block, from `#define IOS_POOL_TABLE_SLOTS` to `ios_pool_free_count`, compiles on its own with gcc -Wall -Wextra -Werror and runs, both with and without MADEIRA_POOL_FULL_KEEP=0.
- Not checked: a full compile of virtual_ios.c. It needs Darwin and Mach headers, which this Linux host does not have.

Laptop compile: pending

Second review: pending
