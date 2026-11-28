# REVIEW guest-bytes-probe-off

## Self-review
- Read: the whole `if (gb_n < 4)` block (:7366-7587) and its comments (:7346-7362). Its writes are to locals (pp, line, hashes, sprintf buffers) and `gb_n`; its one call is `WINE_UNIX_CALL( unix_ios_jit_alias_probe, &pp )` (:7379, :7384), described at :7355-7356 as a pure table walk. So skipping it changes logs only.
- Switch helper copies the ios_sp_on pattern in the same file (:1530-1546): RtlQueryEnvironmentVariable_U, explicit "0" test, cached in a static.
- Judgement call: skip (gate) instead of copying the three 16 KB views through NtReadVirtualMemory. The block is ~220 lines with five raw loops; a gate is the smallest safe change. If the probe is still wanted, `= 0` runs it.
- Applies cleanly: yes. Pristine: clean. all3 has no copy of this file (no earlier patch touches it), so pristine is the base there too. With the other five batch-4 Signals patches: clean.
- Host check: the helper was extracted and compiled with gcc -std=gnu11 -Wall -Wextra with stubbed UNICODE_STRING / RtlQueryEnvironmentVariable_U; default returns 0 (skip). The one-line gate was checked by reading.
- NOT checked: full compile of signal_arm64ec.c (needs the ARM64EC toolchain); no device run.

Laptop compile: pending
Second review: pending
