# fex-repne-bsf-bsr: SecuROM's "repne bsf/bsr" no longer crashes (FEX patch 0006)

Written Nov 21, 2026. Not built, not device-tested.

## What it fixes
Real CPUs ignore an F2 (REPNE) prefix on BSF/BSR. FEX treated "repne bsf" / "repne bsr" as invalid, so the
game got an illegal-instruction exception. FEX-Emu found SecuROM-protected games doing this (issue #6124).
Cause on our side: **unproven** (no Madeira log shows it yet).

## Source
FEX-Emu PR #6126, commit 059a623 (MIT). Two decoder table entries, taken as they are. Unit tests left out.

## Off switch
    env.MADEIRA_FEX_REPNE_BSF = 0
With it off, "repne bsf/bsr" raises an invalid-opcode exception, as before the patch (the decoder still
accepts the bytes; two small handlers pick plain BSF/BSR or the exception). Read once per process.

## Files
0006-decoder-repne-bsf-bsr.patch -> build/fex-patches/. Applies after 0005 on the 0.2.68 FEX tree.
