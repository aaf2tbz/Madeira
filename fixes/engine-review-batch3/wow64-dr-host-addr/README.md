# wow64-dr-host-addr (engine review E012, marker ml-erE012)

## What
32-bit (WOW64) games: when a thread's context sets or clears a hardware execute breakpoint (Dr0-Dr3), FEX must throw away any code it already compiled at that address, so the next run of that code checks the breakpoint. The WOW64 module passed the raw guest address, but the code tracker only takes host addresses. On iOS the guest window does not start at 0, so the call did nothing. An already compiled block at the breakpoint kept running with no #DB.

The fix converts each of the 8 addresses with `GuestWindow::ToHost`, the same conversion the neighbouring `InvalidateGuestCodeRange` uses. Behind a cached switch.

Patch: `wow64-dr-host-addr.patch`, one file: `FEX/Source/Windows/WOW64/Module.cpp`. Apply from the Madeira root with `patch -p1`.

## Why (evidence, pristine 0.2.180)
- `FEX/Source/Windows/WOW64/Module.cpp:640` `InvalidationTracker->InvalidateAlignedInterval(Context->Dr0, 8, false);`. The same raw-value call is repeated for Context->Dr1-Dr3 and State.Dr[0..3], through `:671` `InvalidationTracker->InvalidateAlignedInterval(State.Dr[3], 8, false);`.
- The Dr values are GUEST addresses. The frontend compares them with the guest RIP: `FEX/FEXCore/Source/Interface/Core/Frontend.cpp:106` `if (Address >= Thread->CurrentFrame->State.Dr[i] && ...`.
- The tracker takes HOST addresses: `FEX/Source/Windows/Common/InvalidationTracker.h:31` "Every address this class stores, queries and hands to the OS ... is a HOST address". It clips to the window before calling FEXCore: `InvalidationTracker.cpp:1224-1232` (`if (GuestBase) { ... const uint64_t Begin = std::max(Address, GuestBase); ... if (Begin >= End) { return; } Address = Begin - GuestBase;`). A raw guest address (below GuestBase) therefore returns there with nothing invalidated.
- Same file, correct conversion: `WOW64/Module.cpp:1052` `InvalidationTracker->InvalidateAlignedInterval(GuestWindow::ToHost(Start), Length, false);`. ToHost is `return Base + Guest;` (`:321-323`). With Base 0 (identity map, non-iOS) it is a no-op, so the fix is correct there too.
- State.Dr[] stays guest (it is assigned from Context->DrN at `:677-680` and read by the frontend, `Frontend.cpp:101-108`), so only the tracker arguments change.

## Games
Overwatch 2 / Battle.net (32-bit helpers) is listed on the finding. It is unproven: no log line exists on this path (findings.json E012 log verdict). More generally: 32-bit games whose protectors use hardware execute breakpoints for anti-debug or anti-tamper. This is the 32-bit counterpart of pending-prs/dr-pass, which is ARM64EC only.

## Off switch
```
env.MADEIRA_WOW_DR_HOST_ADDR = 0
```
Read once per process, the first time a context with a changed Dr0-Dr3/Dr7 is loaded. It uses the same cached-lambda pattern as `MadeiraWowX87Flags` in the same function. "0" passes the raw guest value again (old behaviour). Unset, or any other value: the new behaviour.

## Online
Online: https://github.com/FEX-Emu/FEX/commit/18cc74c ("Wow64: Implement support for breakpoints", PR #6045) and https://github.com/FEX-Emu/FEX/commit/c218167. Upstream main (d663eb8, checked in the local FEX mirror) still calls `InvalidateAlignedInterval(Context->Dr0, 8, false)`, which is fine there because guest == host. The mix-up is Madeira-only (guest window). Note: when FEX is rebased onto #6045 this code changes, and the conversion must be kept.

## Credit
None (no code from other projects).

## Test
No new log line. To see it work: a 32-bit program that sets an execute breakpoint (SetThreadContext with Dr0 + Dr7 L0, RW0=00) on code that has already run should now stop there with a debug exception (the frontend's `HitBreakpoint` path, `Frontend.cpp:107`). A run with `env.MADEIRA_WOW_DR_HOST_ADDR = 0` should run past it. Exception code not checked here. In a game log, look for a protector that no longer reports a debugger or tamper error, or for new debug exceptions in a 32-bit process where there were none before.

## Needs rebuild of
FEX (xtajit.dll, WOW64 module only).

## ConfigCatalog
New key `MADEIRA_WOW_DR_HOST_ADDR` (default on; "0" = old behaviour). The build thread should regenerate the catalog.
