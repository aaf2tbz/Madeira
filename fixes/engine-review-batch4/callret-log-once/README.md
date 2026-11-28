# callret-log-once (engine review E098, marker ml-erE098)

## What
FEX printed the `[callret] zero-by-decommit rev=ml900 ...` ERR line for every new thread. It now prints it for the first thread of each process only. The decommit itself (`VirtualDontNeed`) is unchanged and still runs on every thread.

Patch: `callret-log-once.patch`, one file, `FEX/Source/Windows/Common/CallRetStack.h` (inside the existing `#ifdef FEX_IOS_HOST` block). Apply from the Madeira root with `patch -p1`.

## Why (0.2.180 source = scratchpad/src/Madeira)
- `FEX/Source/Windows/Common/CallRetStack.h:218-220`: `LogMan::Msg::EFmt("[callret] zero-by-decommit rev=ml900 base={:#x} size={:#x} ...` runs in `InitializeThread`, once per thread, with no once-guard (the geometry line below it already prints once per process with `static bool reported`, :239).
- Log evidence (findings.json E098): `/mnt/project-files/games/cs2/vaiskl-test18-cs2-log.txt` has 334 such lines (old build, tag `[TI-IC]` then), for example line 1798 `E 4C [TI-IC] zero-by-decommit rev=ml900 base=0x7c04c10000 size=0x200000 ...`.
- The env read copies the existing `std::call_once` pattern of `GetInjectMode` in the same file (:61-81).

Not changed (finding's second half): the `IosCbEntryLog` capture in `Dispatcher.cpp:748-763`. The finding rates its cost "tiny"; left alone.

## Games
CS2, Cyberpunk 2077 and any game that starts many threads: log size only. CS2: confirmed on an old build (334 lines); Cyberpunk: unproven (no full log here).

## Off switch
```
env.MADEIRA_FEX_CALLRET_LOG_ONCE = 0
```
"0" prints the line for every thread again (old behaviour). Unset or "1" = first thread only. Read once per process (call_once). ConfigCatalog note: new key MADEIRA_FEX_CALLRET_LOG_ONCE, the build thread regenerates the catalog.

## Online
Nothing found (from the E098 online check in findings.json: "FEX CallRetStack log, zero-by-decommit", Madeira-local; upstream main has no such line).

## Credit
None (own code).

## Test
On the iPad, in any game log: exactly one `[callret] zero-by-decommit rev=ml900 ... [ml-erE098: first thread only, MADEIRA_FEX_CALLRET_LOG_ONCE=0 logs all]` line per FEX process (one for xtajit64, one for each WOW64 process), instead of one per thread. With the switch at 0: one per thread, without the bracket note.

## Needs rebuild of
FEX (both xtajit64.dll and xtajit.dll include this header).
