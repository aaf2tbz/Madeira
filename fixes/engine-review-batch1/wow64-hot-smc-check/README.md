# wow64-hot-smc-check (engine review item 11, marker ml-er11)

## What
32-bit (WOW64) games: once a code page turns "hot" (too many write faults, so FEX stops write-protecting it), FEX now compiles that page's blocks with a check of their own bytes before every instruction. Without this check, nothing caught later writes to the page, and old translated code kept running. The ARM64EC module already does this. WOW64 turned hot pages on but never answered FEXCore's "is this page hot?" question.

Patch: `wow64-hot-smc-check.patch`. It changes one file, `FEX/Source/Windows/WOW64/Module.cpp`:
- adds the `WowSyscallHandler::IsHotSMCCodePage` override
- adds a cached static switch
- reads the switch in BTCpuProcessInit, next to the existing ml2020 hot-page setup

Apply from the Madeira root with `patch -p1`.

## Why (evidence, 0.2.180 source = scratchpad/src/Madeira/FEX)
- WOW64 enables hot pages: `Source/Windows/WOW64/Module.cpp:1458-1463`, `InvalidationTracker->EnableHotSMCPages(HotThreshold);` (default 64).
- The only override is in ARM64EC: `Source/Windows/ARM64EC/Module.cpp:1513`, `bool IsHotSMCCodePage(uint64_t Address) override {`. WOW64 has none, so it gets the default at `FEXCore/include/FEXCore/HLE/SyscallHandler.h:43-44`, `return false;`.
- The consumer is `FEXCore/Source/Interface/Core/Core.cpp:1217-1222`. There `HotSMCBlock` turns on the per-instruction check at `:1324`.
- The tracker's contract: `Source/Windows/Common/InvalidationTracker.h:64-67` says hot pages "validate their code per instruction (SyscallHandler::IsHotSMCCodePage)".

### Checking the address conversion
- FEXCore passes GUEST pages:
  - `Core.cpp:1219` loops over `BlockInfo->CodePages`.
  - Those come from `Frontend.cpp:1935` `CurrentCodePage = PC & FEX_PAGE_MASK`, with `PC` the guest RIP (`Frontend.cpp:1911` `EntryPoint = PC;`). `Core.cpp:1200-1201` says "GuestRIP itself is passed on unchanged".
- The tracker stores HOST pages: hot pages are counted from the fault address (`InvalidationTracker.cpp:699` `CountSMCWriteFault(FaultAddress & MADEIRA_TRAP_PAGE_MASK)`). `InvalidationTracker.h:29-31` says "Every address this class stores, queries ... is a HOST address".
- So the override converts with `GuestWindow::ToHost` (`WOW64/Module.cpp:321-323`, `return Base + Guest;`). That is the same conversion the neighbouring overrides use: `MarkGuestExecutableRange` (:1048) and `InvalidateGuestCodeRange` (:1052).
- `IsHotSMCPage` masks to the 16 KB trap page itself (`InvalidationTracker.cpp:867`), so a 4 KB guest page lands in the right host trap page whatever the window base's alignment.
- The emitted check reads code through the guest window: `FEXCore/Source/Interface/Core/JIT/BranchOps.cpp:544-546` (`ValidateCode` uses `GetGuestMemReg`). Core.cpp:1327-1328 says "The address handed to _ValidateCode below stays guest; DEF_OP(ValidateCode) applies the window itself."
- With Base 0 (not iOS) ToHost is the identity, so the override is correct there too.
- I did not copy ARM64EC's pool-alias and section-views branches. WOW64 has no IosJitReverseTranslate, and part1b only asks for the hot-page half.

Remaining gap (not fixed here, part1b finding 5): WOW64's InvalidateGuestCodeRange has no jit-inval NoFilter. A hot page that is still executable passes the filter (`InvalidationTracker.cpp:622`, XIntervals intersect). One whose X permission was removed meanwhile would be skipped.

## Games
These ties are inferred, not proven: 32-bit titles with protectors or unpackers, or with code and data on one page. The ml2020 comment (WOW64/Module.cpp:1454-1456) names "a 32-bit title's protector DLL that unpacks code into a page it also executes from". Part1b also lists BO2 (text issue), GMod 32-bit and older 32-bit Mono/Unity games as possible.

## Off switch
```
env.MADEIRA_WOW_HOT_SMC_CHECK = 0
```
It is read once in BTCpuProcessInit. "0" restores the old answer (never hot). Unset or any other value turns the check on. `env.MADEIRA_SMC_HOT_PAGE = 0` still turns hot pages off altogether, as before.

ConfigCatalog note: new key `env.MADEIRA_WOW_HOT_SMC_CHECK` (source FEX/Source/Windows/WOW64/Module.cpp, category FEX). Default on, "0" = WOW64 never reports hot pages to FEXCore. The build thread regenerates the catalog.

## Online
Nothing found. IsHotSMCCodePage is Madeira-only, and upstream FEX has no hot-page concept I could find. Searched: "FEX-Emu WOW64 IsHotSMCCodePage SMC invalidation tracker wow64 self-modifying code page" (results: https://deepwiki.com/FEX-Emu/FEX/2.5-windows-support, https://github.com/FEX-Emu/FEX/releases). gitlab.freedesktop.org (Mesa) is blocked from here and is not relevant to FEX.

## Credit
None. It mirrors Madeira's own ARM64EC override. No code from another project. Not BCD.

## Test (iPad log)
- Once per 32-bit process, after `[smc-hot] wow64: hot SMC pages on ...`: `[smc-hot] ml-er11 wow64: per-instruction check of hot pages on` (or `off (MADEIRA_WOW_HOT_SMC_CHECK=0)`).
- In a 32-bit game that logs `[smc-hot] page 0x... took 64 write faults within a second`, look for the old symptom: a stale-code crash or wrong behaviour after that line. It should stop. Expect it to run slower on those pages.

## Needs rebuild of
FEX (WOW64 module, libwow64fex).
