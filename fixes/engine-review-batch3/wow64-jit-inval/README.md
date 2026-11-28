# wow64-jit-inval (engine review E013, marker ml-erE013)

## What
jit-inval (Overwatch 2 fix 4) has two parts. Today both exist only in the 64-bit (ARM64EC) module:
1. FEXCore skips its per-instruction code check on an instruction that failed to decode. That check covers 0 bytes and made a NoExec stub ask for its own removal forever.
2. When FEXCore itself asks to remove code (`InvalidateGuestCodeRange`), the tracker's "no code here" filter must not skip the request.

This patch adds the same pair to the 32-bit (WOW64) module, behind a new switch that is OFF by default. The finding asked for default-off for the first test, because this changes SMC handling for every 32-bit game. One flag drives both parts: FEXCore's existing `FEX_MadeiraJitInvalCheck`, which is 0 in WOW64 today. When it is set, InvalidateGuestCodeRange passes NoFilter.

Patch: `wow64-jit-inval.patch`, one file: `FEX/Source/Windows/WOW64/Module.cpp`. Apply from the Madeira root with `patch -p1`. The patch has 2 lines of context, not 3 (`diff -r -U2`). With 3 lines, hunk 2's last context line is the line batch 1's wow64-hot-smc-check inserts after, and it applied there only with fuzz 1. With 2 lines it applies with no fuzz on both trees.

## Why (evidence, pristine 0.2.180)
- WOW64 passes no NoFilter: `FEX/Source/Windows/WOW64/Module.cpp:1051-1053` `InvalidationTracker->InvalidateAlignedInterval(GuestWindow::ToHost(Start), Length, false);`.
- ARM64EC does: `FEX/Source/Windows/ARM64EC/Module.cpp:1435` `// madeira [jit-inval]: a removal FEXCore asked for is never filtered (MADEIRA_EC_JIT_INVAL=0: old behaviour).` and `:1443` `InvalidateAlignedInterval(Start, Length, false, NoFilter != 0);`.
- ARM64EC sets the FEXCore half: `ARM64EC/Module.cpp:1873` `FEX_MadeiraJitInvalCheck = (JitInval && JitInval[0] == '0') ? 0 : 1;`.
- FEXCore default: `FEX/FEXCore/Source/Interface/Core/Core.cpp:158-161` "Set from the ARM64EC frontend (MADEIRA_EC_JIT_INVAL=0 clears it); 0 in WOW64 = old behaviour." / `uint32_t FEX_MadeiraJitInvalCheck = 0;`. The global is extern "C" with no #if around it, so the WOW64 link has it (each PE links its own FEXCore).
- Consumer: `Core.cpp:1323` `const bool CheckThisInst = !FEX_MadeiraJitInvalCheck || (TableInfo && DecodedInfo->InstSize != 0);`.
- NoFilter's effect is in the shared tracker: `FEX/Source/Windows/Common/InvalidationTracker.cpp:625-635` (if `NoFilter && !MayHoldCode`, force `MayHoldCode = true` and log the first 16 as `[jit-inval] rev=jit-inval-2 forced removal at ...`).
- Batch 1's wow64-hot-smc-check README names this as its remaining gap: "WOW64's InvalidateGuestCodeRange has no jit-inval NoFilter".

## Games
32-bit protected games: Battle.net 32-bit helpers (Overwatch 2 launcher) are on the finding. Inferred and unproven. The 0.2.97 OW2 launcher log shows a 32-bit process with `[smc-hot] wow64: hot SMC pages on`, but no 32-bit NoExec-stub loop is logged (findings.json E013 log verdict). Chance: low to medium.

## Off switch
Default OFF. To turn it on for a test:
```
env.MADEIRA_WOW_JIT_INVAL = 1
```
Only the exact value "1" turns it on. Unset, "0" or anything else keeps the old behaviour: the flag stays 0, the code check runs as before, and NoFilter is false. It is read once in BTCpuProcessInit, after `CPUFeatures.emplace` and before any guest code runs. It is a separate key from `MADEIRA_EC_JIT_INVAL`, so the 32-bit side can be tested without touching the 64-bit default.

Default-off is used because the finding says so (E013: "Use a default-off switch for the first test"). Once it has been tested, flip the default (`!= '0'`) in a follow-up.

## Online
Online: https://github.com/FEX-Emu/FEX/commit/7ed17f6 (InvalidateGuestCodeRange cleanup) is related only. Upstream has no NoFilter / jit-inval equivalent (upstream main d663eb8 `Source/Windows/WOW64/Module.cpp:595` `InvalidateAlignedInterval(Start, Length, false);`, checked in the local FEX mirror). This is Madeira-local.

## Credit
None. This mirrors Madeira's own ARM64EC jit-inval (pending-prs/jit-inval, already in the tree as build/fex-patches/0007).

## Test
On the iPad, every 32-bit process logs one line at start:
- `[jit-inval] ml-erE013 xtajit off` (default), or
- `[jit-inval] ml-erE013 xtajit on (MADEIRA_WOW_JIT_INVAL=1)`.

With it on, a 32-bit protector that used to spin at 100% CPU on a NoAccess stub should now take the execute fault. If the filter would have dropped a JIT-requested removal, you will see up to 16 `[jit-inval] rev=jit-inval-2 forced removal at ...` lines. Note: that existing log text mentions `MADEIRA_EC_JIT_INVAL=0`; in a 32-bit process the key that matters is `MADEIRA_WOW_JIT_INVAL`. The text is shared tracker code and is not changed here.

## Needs rebuild of
FEX (xtajit.dll, WOW64 module only).

## ConfigCatalog
New key `MADEIRA_WOW_JIT_INVAL` (default off; "1" = on, anything else = old behaviour). The build thread should regenerate the catalog.
