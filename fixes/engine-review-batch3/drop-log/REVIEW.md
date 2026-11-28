# REVIEW: drop-log

## Self-review
- Read pristine madeira_d3d12.c 620-643 (mad_skip_at), 4604-4750 (exec_begin_render), 4940-5090 (static-cbv latch, copy and report), 5730-5790 (exec_arg_slot_for) and 8636-8660 (the exec_draw callers).
- Nothing drawn changes. The only state touched is new static counters and, for (b), g_scbv_skipped, which is a report-only counter (5089).
- In (a), every variable used is already in scope there: i, n, offsets, rs, e; e->crs, e->cpso and e->pso are used the same way by the null-root log a few lines below (5770-5773). MAD_ARG_SLOT_BYTES is `1088u`, so %u is right.
- In (b), nt is the number of tables that would have been copied, so the count is per table, like the 5041 refusal.
- In (d), with the switch at 0, the exact old line is printed on every failure.
- Applies cleanly: yes, on pristine and on scratchpad/all2 (batch 1 + batch 2), with offsets only (the first hunk lands 1 line off on all2). It stacks with my other batch-3 d3d12 patches and with out3/d3d12-no-drawable-log and out3/d3d12-resize-buffers.
- Host check: mad_drop_log_on and mad_drop_say were compiled with clang -Wall -Wextra -std=c11 and run in scratchpad/hc3/snip.c. 3000 calls gave 19 log slots (1-16, 1000, 2000, 3000). The four call sites were NOT compiled (no Windows/mingw toolchain here). They were checked by reading.
- Not checked: a real build, and running it on a device.

## Laptop compile: pending

## Second review: pending
