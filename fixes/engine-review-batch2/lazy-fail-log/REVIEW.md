# REVIEW: lazy-fail-log

## Self-review
- Checked against pristine 0.2.180: madeira_d3d12.c 1060-1071 (pso time report), 6224-6280 (mad_pso_realize / mad_cpso_realize) and 10490-10505 (where the report is called).
- The failure branches (F:6252-6255, 6273-6276) are reached once per pipeline at most, because they clear lazy / lazy_cs while holding p->rlock. So the log cannot repeat a pipeline.
- A forward declaration `static volatile LONG g_pso_lazy_failed;` was added at F:1064. In C this is a tentative definition and is compatible with the existing one at F:6233 (both are `static volatile LONG`). A prototype for mad_lazy_fail_log_all was added there too.
- The env parse is explicit: only "0" (length 1) turns it off.
- Applies cleanly: yes. `patch -p1 --dry-run` on a pristine copy passes. It also applies with no fuzz on top of the batch-1 d3d12 hunk (diag-quiet-defaults), d3d12-dual-source-mrt, d3d12-residency-noop and the three other batch-2 patches here (rs-heap-flags, dev-worker-leak, child-devref), in any order.
- Host check: there is no mingw/ARM64EC toolchain here, so the full file was not compiled. mad_lazy_fail_log_all was compiled and run with clang -Wall -Wextra in a stub harness (scratchpad/hc2/pe_snip.c) with no warnings. Braces and parentheses balance in the diff. The changed d3d12_log format strings were checked by hand: "%s" gets lzf, and "%ld" gets (long)n.
- Not checked: an actual build, and running it on a device.

## Laptop compile: pending

## Second review: pending
