# d3d12-root-params-64 (Cyberpunk 2077, for 0.2.27)

What: Madeira's own D3D12 (madeira-d3d12) took at most 32 root parameters. Cyberpunk 2077 logs
`D3D12SerializeRootSignature: 36 parameters exceeds the 32 this build handles` just before its null-read
crash (sentry/cyberpunk-2026-11-16.md). D3D12 itself allows 64. This raises MAD_ROOT_PARAM_MAX to 64.

Checked in madeira_d3d12.c (test/test27 258b0214, on 0.2.26 c8d696a4):
- Every array indexed by a root parameter is sized by MAD_ROOT_PARAM_MAX (params, scbv_*, root_off, rec_tab,
  lat_*, root/consts/croot/cconsts, dg_*, ug_va, sc_*, sd_root, sc_root, todo/w/offsets locals), so they grow
  with it. One prototype said `UINT offsets[32]`; now MAD_ROOT_PARAM_MAX. No 32-bit mask is indexed by root parameter.
- Reflection: MAD_LOC_MAX was 64; a 64-parameter signature plus the converter's static-sampler table entry is 65,
  so it is now 72.
- The converter side (madeira_ir_unix.mm) allocates its parameter array from the count (calloc(np)): no cap there.
- What does NOT grow: the 1088-byte per-draw argument slot, where root arguments must end before the draw
  parameters at byte 512 (MAD_ARG_DRAWPARAMS_OFF). The converter's layout is 4 bytes per root constant and 8 per
  table/root descriptor, plus 8 for the static-sampler table. With 32 parameters that always fitted; with 64, an
  all-tables signature that also has static samplers needs 520 bytes. New mad_root_layout_fits() refuses such a
  signature in CreateRootSignature (E_NOTIMPL, `[d3d12-root-params-64] ... refused` log) instead of letting it
  overwrite the draw parameters. Every legal signature of up to 63 parameters fits; Cyberpunk's 36 needs ~296 bytes.
- Memory: the per-encoder root/constant arrays double (consts[64][64] = 16 KB each, a few per command list).
- tests/windows/rsdeser_test.c mirrors the constant; updated to 64.

Compile: madeira_d3d12.c compiled for arm64ec with the pinned llvm-mingw (-O2 -Wall): 0 errors, the same 3
warnings as the unpatched file. The build rebuilds d3d12-pe by itself when its source changes (it did for 0.2.26).
Host check: tests/host/check-d3d12-root-params-64.py PASS (and FAILS on unpatched 0.2.26).
Not device-tested. Not proven to be the Cyberpunk crash; it removes the refused root signature seen before it.

Marker (marker.txt): 258b0214 | src:madeira-d3d12/src/pe/madeira_d3d12.c | [d3d12-root-params-64]
Apply: git am d3d12-root-params-64.patch (made with git format-patch from test/test27).
