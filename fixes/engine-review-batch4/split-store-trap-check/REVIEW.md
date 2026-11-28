# REVIEW split-store-trap-check

## Self-review
- Read: ios_alias_write_is_trapped (:2304-2315), ios_alias_write (:2333-2381), ios_alias_store_pair_ex part loop (:3270-3320, which already tests each part), the ml1276 branch (:5916-5960), the ml1283 branch (:5978-6054), the alias_fault dispatch (:6398-6402), honor_guest_prot setup (:5426-5441).
- `alias_fault` is declared 0 at the top of the decoder block (:5448) and only the matching else-if branch sets it, so the refusal message and the dispatch can only come from this part loop.
- After the `break`, `done != bytes`, so nothing is written and Rn is not written back (the ml1283 writeback is inside `if (done == bytes)`).
- Applies cleanly: yes. Pristine: dry-run clean. On all3 (all 53 earlier patches): clean, offset 23, no fuzz. With the other five batch-4 Signals patches, in both orders: clean, no fuzz. On pristine + bo3-stp-sd-emul + oversize-reserve-min-mb (ntdll-unix part) + fh6-keep-jit-regs: clean.
- Host check: the two new helpers (switch + `ios_er_split_part_trapped`) were extracted from the patched file and compiled with gcc -std=gnu11 -Wall -Wextra against a stub `ios_alias_write_is_trapped`. Run: a 16-byte part at +0xff8 with +0x1000 trapped returns +0x1000; a part on an untrapped page returns 0.
- NOT checked: the whole signal_arm64_ios.c was not compiled (no iOS SDK); the edited branches were checked by reading only. Nothing ran on a device.

Laptop compile: pending
Second review: pending
