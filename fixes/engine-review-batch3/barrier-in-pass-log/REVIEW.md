# REVIEW: barrier-in-pass-log

## Self-review
- Read pristine madeira_d3d12.c 2486-2540 (f7 barrier classes, f6_rar_only, f7_census_barrier), 2670-2690 (exec_end), 4604-4750 (exec_begin_render), 8636-8660 (attachless-split), 10400-10428 (MC_BARRIER replay) and 20380-20420 (list_ResourceBarrier).
- Behaviour: none changes apart from log lines. exec_bip_mark only reads the barrier and sets two new UINT8 fields in struct mad_exec. struct mad_exec is memset at replay start (10329), so the fields start at 0.
- The mark is taken only after the existing close decision, and only if e->renc is still open and pass_draws > 0. Read-to-read barriers are ignored. The mode-6 f6-rar early `break` (10408) never reaches the mark, which is correct, because that barrier is RAR anyway.
- exec_begin_render clears the mark on every call. It reports only in the reuse branch (exec_same_targets), which is the "next draw is in the same pass" case. If the pass was closed in between (exec_end sets renc = 0, 2680), exec_same_targets fails, and the mark is dropped silently.
- The cls value comes from cls[] (never BC_NONE: each entry starts as BC_ALL, 20396) and from cls_noref (BC_NONE is mapped to BC_RAR). The name table is indexed only when cls <= BC_ALL.
- Applies cleanly: yes, on pristine and on scratchpad/all2 (batch 1 + batch 2), with offsets only. It stacks with my other batch-3 d3d12 patches and with out3/d3d12-no-drawable-log and out3/d3d12-resize-buffers.
- Host check: mad_bip_log_on, exec_bip_mark and exec_bip_report were compiled with clang -Wall -Wextra -std=c11 in a stub harness (scratchpad/hc3/snip.c) and run. RAR gives no mark. A UAV barrier gives class 3. BC_ALL on an attachment sets att. cls_noref UAV gives a mark. pass_draws = 0 gives no mark. The report line was printed. The edits inside exec_begin_render and the MC_BARRIER case were NOT compiled (no Windows/mingw toolchain here). They were checked by reading.
- Not checked: a real build, and running it on a device. The real E058 fix (a pass split) is not written.

## Laptop compile: pending

## Second review: pending
