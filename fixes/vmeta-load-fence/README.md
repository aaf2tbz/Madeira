# vmeta-load-fence (CS2 NULL+8 crash) — NOT compiled, NOT tested, off by default

Switch: `env.MADEIRA_EC_VMETA_LOAD_FENCE = 1` (default off). Log line on start: `[vmeta-load-fence] rev=vmeta-load-fence-1`.
Patch applies from the FEX root (`patch -p1`) to 0.2.180 sources: Core.cpp, OpcodeDispatcher.h, ARM64EC/Module.cpp.

## What it does
With MSVC volatile metadata, FEX uses ordered loads (ldapr) only for the listed loads; unlisted loads are plain ldr. A plain load can then finish AFTER a later metadata-forced TSO load, which x86 never allows. The patch puts a load fence in front of a forced-TSO load when a plain load came earlier in the same metadata block.

## Why for CS2
Crash is `ldr x25,[x27,#8]`, addr 0x8, in rendersystemdx11.dll rva 0x4a74e (`48 8b 73 08`), inside a lock-free list pop (see plans/discord-games-2026-11-28.md, CS2 sections). A stale node->next read passing the head re-check gives exactly NULL+8. 5 of 5 recent runs crash there. Cause is still unproven; this is the best-fitting lead.

## Credit
Utkarsh Dalal, GameNative/FEX commit 7a7b3cd (patch 0006, PR #5, merged Oct 21 2026). FEX is MIT. His own stress test failed in 2-5 s without it and ran 60 s clean with it (his claim, on an Odin 3, not ours).
Online: https://github.com/GameNative/FEX (PR #5); MetalSharp-Wine PR #95 is the same lead.

## Hand-port notes
Hunks 4-5 were applied by hand into our `_LoadMemAutoTSO` bodies (they contain our IosXlate / IosXl.On code). Pair-load path also calls it. Overlap: none with smc-block or keep-jit-regs.

## Retest (needs a build with this patch)
CS2, 181 config + `env.MADEIRA_EC_VMETA_LOAD_FENCE = 1`. Pass = past 2 minutes without the NULL+8 read; fail line = same pc/addr. Check the `[vmeta-load-fence]` line says "on".
