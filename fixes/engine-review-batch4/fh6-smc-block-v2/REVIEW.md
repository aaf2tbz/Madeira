# Self-review
- Built v2 by applying the queued fh6-smc-block.patch to copies of pristine Core.cpp and ARM64EC/Module.cpp, editing three lines (gate, NewRIP, rev tag) plus two comments, and diffing again. A line diff of v1 vs v2 `+` lines shows only those changes.
- Applies cleanly: `patch -p1 --dry-run` from a Madeira-root layout on pristine 0.2.180: clean. On the all3 ARM64EC/Module.cpp (53 earlier patches): clean, hunk 2 offset 1 line. No earlier patch touches Core.cpp (all3 has no Core.cpp).
- Clash: replaces pending-prs/fh6-smc-block (same hunks). Overlap notes of that README still hold (l1-null-guard, fex-playport-split-mono: other lines).
- Host check: none possible for Core.cpp (FEXCore JIT, no ARM64EC toolchain here). Checked by eye: `HotSMCBlock` is declared before use (pristine Core.cpp:1217), the expression types are unchanged.
- Not checked: that `_ThreadRemoveCodeEntry` with NewRIP = Block.Entry re-enters a multiblock correctly when Block is not the first block of the multiblock; the per-instruction path and Core.cpp:1276 use the same `X - GuestRIP` form, so it should be the same case as theirs (inferred).

Laptop compile: pending
Second review: pending
