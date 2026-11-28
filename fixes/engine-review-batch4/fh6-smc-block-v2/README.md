# fh6-smc-block-v2 (engine review E002, marker ml-erE002)

## What
A corrected copy of the queued `pending-prs/fh6-smc-block/fh6-smc-block.patch` (block-level SMC check, off by default). It REPLACES that patch; do not apply both. Two changes against the queued patch, nothing else:
1. When a chunk's CRC does not match, the thread now resumes at the block's first instruction. The queued patch resumed at the failing chunk, so the instructions of the chunks before it were skipped and never ran.
2. Hot SMC pages keep the per-instruction check. The block-level check is no longer used for them.
The log tag becomes `rev=smc-block-2` so a log shows which version ran.

Patch: `fh6-smc-block-v2.patch`, Madeira-root paths (`a/FEX/...`), apply with `patch -p1` from the Madeira root. (The queued v1 uses FEX-root paths.) Files: `FEX/FEXCore/Source/Interface/Core/Core.cpp`, `FEX/Source/Windows/ARM64EC/Module.cpp`.

## Why (patched tree = pristine 0.2.180 + this patch)
- All chunk checks are emitted at block entry, before the per-instruction loop: Core.cpp:1293 (the `while (First < InstsInBlock)` chunk loop) comes before :1337 (the `for (size_t i = 0; i < InstsInBlock; ++i)` loop). So on a mismatch in any chunk, no instruction of the block has run.
- The queued patch passed `Block.Entry + Off - GuestRIP` as NewRIP to `_ThreadRemoveCodeEntry` (v1 hunk, the line after `StartNewBlock()`); `Off` is the start of the failing chunk. v2 passes `Block.Entry - GuestRIP` (Core.cpp:1327).
- Compare the per-instruction path: pristine Core.cpp:1350 `auto NewRIP = Thread->OpDispatcher->_EntrypointOffset(GPRSize, InstAddress - GuestRIP);` resumes at the instruction being checked, the first one that has not run. The block-level equivalent of "first one that has not run" is `Block.Entry`. Pristine Core.cpp:1276 already exits to `Block.Entry - GuestRIP` for the same block.
- Hot pages: `HotSMCBlock = true` comes from `SyscallHandler->IsHotSMCCodePage` (pristine Core.cpp:1217-1221). The queued patch's own comment says a write to the block's own next instruction "is not seen until the block is entered again". Hot pages are exactly the pages written many times a second, so v2 keeps them on the per-instruction check (Core.cpp:1286-1289).

## Games
Forza Horizon 6 (the queued patch's target, switch on per game). If the switch is turned on more widely: Project Zomboid (HotSpot code cache, hot pages) and protected games. All inferred; the patch has never shipped (findings.json E002: "not in any shipped build").

## Off switch
Same as the queued patch, default OFF:
```
env.MADEIRA_EC_SMC_BLOCK = 1
```
turns it on. Unset or anything else: off, and the emitted code is the same as without the patch (the only change to the old path is `!BlockSMC &&`, false when off). No new env key.

## Online
Not checked online: the source fork (TimmyTurner51/fh6-wine-fex) is not reachable from this session (GitHub API answered "access ... not enabled"). Upstream FEX has no block-level SMC check to compare against (findings.json E002 online note: checked).

## Credit
Same as the queued fh6-smc-block README: idea and code shape from TimmyTurner51/fh6-wine-fex `fex/0002-block-level-smc-validation.patch`, FEX is MIT, permission from the author per Cameron. The two v2 changes are own code.

## Test
On the iPad, FH6 with `env.MADEIRA_EC_SMC_BLOCK = 1`: the start-up line reads `[smc-block] rev=smc-block-2 xtajit64 on (MADEIRA_EC_SMC_BLOCK=1)`. With the switch off, OW2/BO3 goldens must be unchanged (`... off`).

## Needs rebuild of
FEX (xtajit64.dll; Core.cpp is also in the WOW64 build, where the switch is never set).
