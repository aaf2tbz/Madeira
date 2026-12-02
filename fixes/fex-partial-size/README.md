# fex-partial-size (FEX patch, Overwatch 2 / Blizzard loaders) — LATENT FIX

Written Nov 21 2026 by the Battle.net/OW2 thread. WRITTEN, NOT COMPILED, NOT DEVICE-TESTED.
File: FEXCore/Source/Interface/Core/Frontend.cpp, Decoder::DecodeInstruction, the `if (HitNonExecutableRange)`
branch (our tree ~line 1126 per the build thread: `return DecodeInst->InstSize ? PARTIAL_DECODE_INST : NOEXEC_INST;`).
Patch made against upstream FEX-Emu/FEX main Frontend.cpp (raw GitHub, Nov 21); context may need refreshing.
Adds `#include <atomic>` and `<cstdlib>`. Code under `#ifdef FEX_IOS_HOST`.

## Source (idea only, own code)
FEX-Emu/FEX issue #6141 "[Overwatch]: hang ~2 min after launch: partial instruction fetch fault reported at the
instruction start" (open, Nov 19 2026, FEX-2611-53; FEX is MIT). Reporter: HitNonExecutableRange returns NOEXEC_INST
while InstSize is still 0, so the fault lands on the readable instruction start and the game's decrypt handler loops;
their local fix (size = bytes actually read -> PARTIAL) ran 16 min without the hang.

## Is it our bug today?
UNPROVEN / not seen. In our 0.2.60-0.2.64 OW2 logs every page-edge case was decoded as PARTIAL with the boundary
as the fault address (`PartialDecode instruction in entry block: 141C5CFFA` -> `AV EXEC of 141C5D000`), and no
NOEXEC line is near a page end (checked 4 logs: 0 hits; no "[iOS-noexec] RUNAWAY"). The OW2 deaths are explained by
segv-loop-thread (separate fix). This is a latent fix for the same loader, per his "adopt known game fixes" rule.

## What it does
When the decoder hit unreadable bytes and InstSize is 0 but InstructionSize (bytes read from executable memory) is
1..14, set InstSize = InstructionSize so the block is PARTIAL_DECODE_INST and the fault is reported at the first
unreadable byte, like hardware. Logs `[partial-size] #N pc ...` (first 16).

## Switch
Default ON. `env.MADEIRA_FEX_PARTIAL_SIZE = 0` -> old behaviour. Read once. Regenerate the config catalog.
