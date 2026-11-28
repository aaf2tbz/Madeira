# Self-review
- Read wine/dlls/rpcrt4/ndr_stubless.c:480-580 (pristine 0.2.180, scratchpad/src/Madeira).
- Change: one cached helper madeira_ndr_probe_on() before client_do_args, and the probe loop condition at :532 gets `shift_reports < 10 && madeira_ndr_probe_on() &&` first. When off, the loop body never runs, so no slot is read. The cheap shift_reports test is first, so once 10 reports are done the getenv helper is not called either.
- Applies cleanly: yes, `patch -p1 --dry-run` on pristine and on all3 (no earlier patch touches this file).
- Host check: the full file cannot be syntax-checked here (needs widl-generated headers: objidlbase.h missing). The helper was extracted and compiled with clang -Wall -Wextra against stub typedefs; MADEIRA_NDR_PROBE unset/0/off/10 -> 0, 1 -> 1 (scratchpad/hc4/t.c).

Laptop compile: pending

Second review: pending
