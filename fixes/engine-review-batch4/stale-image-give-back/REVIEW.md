# stale-image-give-back review

## Self-review
- The call uses only variables of the same block: `reload_jit`, `offset`, `data_delta`, `alloc_size` (pristine virtual_ios.c:21440-21482). `offset != -1` is guaranteed there (the EXHAUSTED branch at :21484-21502 returned already). `data_delta` is added to `offset` only when `!reload_jit` (:21478), which is the only case that calls the give-back, so `offset - data_delta` is the ledger offset.
- ios_pool_unalloc_range takes ios_pool_lock; the rwx-fail-honest call in the same function (all3 :21551) already does this under the same locks, so no new lock order.
- Nothing has been copied, registered or icache-flushed in the range yet (the memcpy is after the probe, :21516), so freeing it cannot hide live code.
- Applies cleanly: yes. `patch -p1 --dry-run` on pristine 0.2.180 (no offset) and on scratchpad/all3 (all 53 earlier patches; offsets +289/+311, no fuzz). Also applies together with tid-dead-atomic and jumbo-hold-lock in any order tried (this order on both bases).
- Host check: host-test/gen.py extracts ios_stale_image_give_back_on from the patched file; gcc -Wall -Wextra and clang -fsyntax-only, no warnings; unset -> 1, "0" -> 0 with its log line, "1" -> 1, "no" -> 1 (host-test/RUN.txt). The call site itself was NOT compiled (full virtual_ios.c needs the iOS SDK).
- tests/host: the 89 scripts that read virtual_ios.c were run (python3 -I, 300 s each) on a full shadow tree of all3 before and after all three batch-4 memory patches: exit codes identical (68 pass, 21 fail in both; the 21 fail for reasons not related to these patches, e.g. app sources/plutil missing). host-test/res-before.txt, res-after.txt.

Laptop compile: pending

Second review: pending
