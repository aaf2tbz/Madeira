# REVIEW detach-probe-fls-bound

## Self-review
- Read: the probe (loader.c:5285-5335), TEB_FLS_DATA (winternl.h:300-304, :606), thread.c fls_chunk_size (:493-496), fls_index_from_chunk_index (:498-501), RtlFlsSetValue chunk allocation (:666-672).
- Index printed = 0x10 * ((1 << c) - 1) + (k - 1), the inverse of fls_chunk_index_from_index (thread.c:503-512).
- `k` is the probe's existing `unsigned`; the IOS_DP_CHECK macro is unchanged.
- Applies cleanly: yes. Pristine: clean. all3 has no copy of loader.c (no earlier patch touches it). No other batch-4 Signals patch touches loader.c. Other areas' out4 folders do not touch it either (grep of out4 patch headers at writing time).
- Host check: the block and the switch were extracted and compiled with gcc -std=gnu11 -Wall -Wextra (stub TEB/TEB_FLS_DATA, stub RtlQueryEnvironmentVariable_U, same IOS_DP_CHECK macro). Run: a value at chunk 0 [5] prints FlsData[4]; at chunk 1 [32] prints FlsData[47]; hits=2.
- NOT checked: full compile of loader.c; no device run.

Laptop compile: pending
Second review: pending
