# RESULT: engine-review-batch6 (smc-simd-decline)

Checked on the Linux laptop against 0.2.180-og.

## Compile: PASS
Applied on the tree with batches 1-5 (so on batch 4's Module.cpp): clean (patch -p1). Rebuilt arm64ecfex with build/fex-arm64ec/build.sh's cmake flags: libarm64ecfex.dll (6,029,312 bytes, the xtajit64 side) links, no new warnings (only the old X23/X28 Module.S ones).
Three format strings: placeholders = arguments in each: sigbus-diag "declined ... fault={:X}" 4/4, the page dump with fault-page[...] 33/33, "[smc-simd] rev=ml-erE389" 10/10.

## Review: PASS
- Masks checked against the ARM encodings: STR (SIMD&FP, unsigned offset) `& 0x3F400000 == 0x3D000000` (bits 29:24 = 111101, opc<0> = 0, any size/opc<1>); STUR Q `& 0x3FE00C00 == 0x3C800000` (111100, opc = 10, bit 21 = 0, 11:10 = 00); STR (SIMD&FP, pre/post-index) `& 0x3F600400 == 0x3C000400` (111100, opc<0> = 0, bit 21 = 0, bit 10 = 1, so 01 post or 11 pre). STUR B/H/S/D left to FEXCore as the comment says.
- Same outcome as before (claimed, Pc unchanged, the SMC write is already handled), only the misleading "Unhandled JIT SIGBUS" lines become [smc-simd] lines: 16, then every 100,000th. The instruction is read with an acquire load from Pc (it is in a code page FEX owns).
- Off: MADEIRA_FEX_SMC_SIMD_DECLINE=0, read once at process init.
- A test IPA for the tModLoader retest has to come from the PC (the laptop's app build stops at the Metal shader step).
