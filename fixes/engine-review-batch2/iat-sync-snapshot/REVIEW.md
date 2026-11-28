# Self-review

- Read the finding in page/findings.json (E034) and in parts/part3b-virtual-rest.md (around line 158). Checked the quoted lines and the lock owners in pristine virtual_ios.c (cited in the README).
- Change: a helper `ios_iat_sync_slot_same()` placed before ios_trace_image_patch, outside the image-patch-test markers. The sync block takes one snapshot of the slot's scalar fields (jit_base, text_offset/size, reloc_rva/size/delta, pe_image_base) and checks the slot three times.
- The diagnostic `ios_ec_hook_report` / code_ranges block (39186-39212) still reads by idx. It only reads (off unless MADEIRA_EC_HOOK_TRACE=1) and was left as it is.
- Lock handling: both later drop paths unlock `ios_sync_keep_lock` when `keep_locked` is set, as the end of the block does (39470). The first check runs before that lock is taken.
- `pe_start_addr` in the DIR64 block was already an unused variable before this patch. It stays, set from the snapshot.
- The early return for a protection without the READ bit (39060-39063; the finding's minor note) is untouched. Not part of this fix.
- Overlap: a grep of every pending-prs/*/*.patch for NtProtect-sync, ios_sync_keep and reloc_delta found no hits. No batch 1 patch touches 39060-39470. Batch 1's nearest virtual_ios.c hunk is switch-parse-fixes at 41033.
- Applies cleanly to pristine 0.2.180: yes (`patch -p1 --dry-run`). On top of batch 1 (rwx-fail-honest, switch-parse-fixes, diag-quiet-defaults, pool-grace-no-sleep-locked, slot-reuse) plus pool-full-keep: yes, no fuzz, offsets of 160 and 213 lines. Before pool-full-keep: yes.
- Host check, first part: the whole changed sync block, from the bail-out comment to the end of the loop, and the new helper were extracted into a stub harness with prototypes for the called functions. `gcc -std=gnu11 -fsyntax-only -Wall -Wextra` and `clang -fsyntax-only -Wall` gave no errors. The only warning was the unused `pe_start_addr`, which the original code had too.
- Host check, second part: I ran all 89 tests/host/*.py scripts that read virtual_ios.c. Results are the same as pristine (63 pass, 26 fail on both), including check-iat-sync-owner and check-image-patch-trace, which pass. On the batch 1 stack, results equal batch 1 alone.
- Not checked: a full compile of virtual_ios.c (Darwin and Mach headers are not on this host). The race itself was not reproduced.

Laptop compile: pending

Second review: pending
