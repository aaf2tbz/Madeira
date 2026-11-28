# d3d9shim-cs-once

Engine review 2026-11-28, batch 4, area DXMT. Marker `ml-erE211`.
Apply from the Madeira root: `patch -p1 < d3d9shim-cs-once.patch`.

## What
Three critical sections in the i386 d3d9 shim were made lazily: the first thread wins a compare-exchange and initialises, and a losing thread went straight to EnterCriticalSection, possibly before InitializeCriticalSection had finished. A small shared helper now uses three states (0 not yet, 1 in progress, 2 ready). A losing thread yields until the section is ready.

## Why
- dxmt/src/d3d9shim/d3d9shim_main.c:168-170 (pristine, emulated_entry, the default forwarding path): `if (InterlockedCompareExchange(&cs_ready, 1, 0) == 0)` / `InitializeCriticalSection(&cs);` / `EnterCriticalSection(&cs);`.
- Same at d3d9shim_arena.c:73-75 and d3d9shim_object.c:101-111.
- After the patch: helper at d3d9shim_object.h:207-225. Calls at main.c:168, arena.c:73, object.c:103.

## Games
none known. Would show as a rare crash at start when two threads make their first d3d9 call together (a launcher plus a game thread). Crash class, so fixed under the brief's crash rule.

## Off switch
```
none. Precedent: dxmt-zero-init-infos. The old behaviour is a data race (undefined), and when there is no race the result is the same, so a switch back would only bring back the race.
```

Online: nothing found for the d3d9shim race. Related only: https://github.com/doitsujin/dxvk/commit/e5bf902 (dxvk D3D9 device-lock rework).

## Credit
none (Madeira code, GPL-3.0-or-later like the shim).

## ConfigCatalog
no new env key.

## Test
No log line. No change in normal runs.

## Needs rebuild of
DXMT i386 (d3d9shim.dll, installed as d3d9.dll and d3d9shim.dll by build/wine-i386/build.sh).
