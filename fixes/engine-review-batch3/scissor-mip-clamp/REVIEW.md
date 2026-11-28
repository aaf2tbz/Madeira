# REVIEW: scissor-mip-clamp

## Self-review
- Read pristine madeira_d3d12.c 4604-4750 (exec_begin_render: where enc_w / enc_h come from), 4030-4040 (exec_rp_take restores enc_w / enc_h), 4229-4232 (the attachment-less area) and 8725-8746 (the clamp).
- enc_w / enc_h are 0 only when no render encoder is open (2680, 4089). The new line keeps the old tw / th in that case (`e->enc_w && e->enc_h`).
- The other render passes in the file (6144 clear rects, 9933 MSAA resolve) use a local `enc`, not e->renc, so they never reach this clamp.
- Not changed: when the clamped scissor is empty (x1 <= x0), nothing is sent, as before. The pass then keeps its previous scissor. That behaviour already existed and is outside E057.
- The new code goes before the `LONG x0 ...` declarations in that block. That is C99 mixed declarations, which the file already uses elsewhere (for example device_CreateSampler 16716).
- Applies cleanly: yes. `patch -p1 --dry-run` passes on pristine. It applies on scratchpad/all2 (batch 1 + batch 2) with offsets only, and it stacks with the other four batch-3 d3d12 patches of mine and with out3/d3d12-no-drawable-log and out3/d3d12-resize-buffers.
- Host check: mad_sc_pass_clamp_on was compiled with clang -Wall -Wextra -std=c11 in a stub harness (scratchpad/hc3/snip.c) and run. With "0" in the environment it returned 0 and logged the "as before" line. The edited scissor block inside exec_draw was NOT compiled: there is no Windows/mingw toolchain here. It was checked by reading.
- Not checked: a real build, and running it on a device.

## Laptop compile: pending

## Second review: pending
