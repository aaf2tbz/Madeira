# RESULT: d3d12-dual-src-fallback (laptop, 2026-11-29T17:44Z; second review, independent)

## Compile: PASS (with the fix below)
madeira_d3d12.c, arm64ec-w64-mingw32-clang -fsyntax-only -O2 -Wall with build-pe.sh's include dirs. Before and after: the same 3 old unused-function warnings, no errors. Checked on 0.2.180 and on the fix/build-0.2.181 tree (122bf35).
On 0.2.181, hunk 1 does NOT apply at fuzz 0: 181 added ml-erE133's mad_lazy_fail_log_all() after mad_lzlib_restore. Rebased copy: d3d12-dual-src-fallback-181-2.patch.

## Review: FAIL as written, PASS with -2
1. **BUG (the fix never takes effect):** the retry assigns `built` but never stores it. `if (built) { MemoryBarrier(); p->rps = built; }` runs only before the retry. So even when the log says "-> OK", p->rps stays 0: the pipeline counts as failed, p->lazy = 0, its draws are still skipped, and the built pipeline leaks.
   -2 adds `if (built) { MemoryBarrier(); p->rps = built; }` right after the retry (one line). Files:
   - d3d12-dual-src-fallback-2.patch for 0.2.180
   - d3d12-dual-src-fallback-181-2.patch for 0.2.181
2. **Overlap with d3d12-dual-source-mrt (step 150 in 181):** different code (PSO creation vs mad_pso_realize), no textual collision. The policies differ: mrt maps SRC1 to its first-source twin, this maps SRC1 to 0 (INV to 1). The case is different (mrt: more than one real RTV; this one: a build that failed). 181 already has mrt and the Subnautica error is still logged, so this case is not mrt's. Fine, but worth one line in the README.
3. "Unwritten SRC1 reads 0": D3D leaves an unwritten output undefined, so 0 is a reasonable pick but not spec-guaranteed. Wording only.
4. Strips SRC1 on every attachment, including ones with blending off: harmless. Eager path (pso-lazy = 0) not covered: as the README says.
5. Off switch pso-dual-src-fallback = 0 (madeira.cfg, read through mad_cfg_int_pe, only after a failure): OK. Log is capped at 8 lines.
