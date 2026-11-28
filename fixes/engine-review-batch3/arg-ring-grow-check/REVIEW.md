# REVIEW: arg-ring-grow-check

## Self-review
- Read pristine madeira_d3d12.c 552-562 (mad_grow), 1960-1975 (struct mad_list ring fields), 2020-2026 (list destroy), 4788-4892 (chunk get / retire / pool put / grow) and the three callers (4915, 5060, 5742).
- The three mad_grow calls start from the same ring_cap and ask for the same need. When all succeed, c0 == c1 == c2, so storing c0 is right. When one fails, the arrays that already grew keep their new, larger block, and ring_cap stays at the old value. The next call then reallocs them to a size at least as large again. That is safe, just a repeat realloc.
- Applies cleanly: yes, on pristine and on scratchpad/all2 (batch 1 + batch 2), with offsets only. It stacks with my other batch-3 d3d12 patches and with out3/d3d12-no-drawable-log and out3/d3d12-resize-buffers.
- Host check: mad_grow and the new mad_list_ring_grow were compiled with clang -Wall -Wextra -std=c11 and run in a stub harness (scratchpad/hc3/snip.c) with realloc failure injection. 100 grows gave nrings 100 and cap 128. An injected failure on the second array at the 129th grow returned 0, released the chunk, gave the right chunk count and logged one line. A retry then gave nrings 129 and cap 256, and every stored entry was intact.
- Not checked: a real build (no Windows/mingw toolchain here), and running it on a device.

## Laptop compile: pending

## Second review: pending
