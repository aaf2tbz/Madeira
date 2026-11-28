# REVIEW ods-log-safe-read

## Self-review
- Read: ios_log_guest_exception (:9736-9846) and its two callers (:9852, :11077).
- The new block sits before the two old ones and returns after printing; with the switch at "0" it is skipped and the old code runs unchanged. Nothing follows the old blocks in the function, so the `return` skips nothing else.
- Applies cleanly: yes. Pristine: clean. all3: clean (offset 23), no fuzz. With the other five batch-4 Signals patches, both orders: no fuzz. With bo3-stp-sd-emul + oversize-reserve-min-mb + fh6-keep-jit-regs: clean.
- Host check: the block was extracted from the patched file into a harness (gcc -std=gnu11 -Wall -Wextra, no warnings in the block). mach_vm_read_overwrite was stubbed with process_vm_readv, failing the whole read if any byte is unmapped (as on iOS). Cases run: normal A string; A pointer into an unmapped page -> `<unreadable>`; pointer 0x1234 -> `<unreadable>`; A string 6 bytes before an unmapped page with len 512 -> prints `tail!`; normal W string; W pointer unmapped -> `<unreadable>`; W string 8 bytes before an unmapped page -> `abcd`.
- NOT checked: full compile (no iOS SDK); no device run.

Laptop compile: pending
Second review: pending
