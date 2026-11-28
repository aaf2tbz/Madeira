# stuck-store-slots (engine review 2026-11-28, E172, marker ml-erE172)

## What
The stuck-store check (ml1288/ml1292) finishes a store that is stuck across a 16 KB page. It only acts on a thread it has seen on two passes in a row at the same pc and address. It kept those threads in a 64-entry table. When the task has more than 64 threads, the extra threads evict each other on every pass, so the check never acts on them. This patch makes the table 512 entries. Nothing else changes.

## Why (0.2.180 pristine, read)
- build/ntdll-unix/server_ios.c:3958 `#define ML1288_SLOTS 64`; :3959 the table.
- :4019-4020: one `now` for the whole pass.
- :4040-4048: on a miss, `for (slot = 0, i = 1; i < ML1288_SLOTS; i++) if (ios_stuck[i].seen_ms < ios_stuck[slot].seen_ms) slot = i;` and then `continue;`. Every slot already seen in this pass has the same `seen_ms`, so with ties the strict `<` keeps slot 0. Thread 65 onward keep taking slot 0, and the thread that was in slot 0 is evicted each pass.
- All pseudo-processes plus Metal, GCD and FEX threads are in one Mach task (`task_threads( mach_task_self(), ...)`, :4021).
- Host simulation (host-harness.c, built from the patched lines; 10 passes, a thread counts as tracked with 5+ hits): 64 slots: 100 threads -> 73 never tracked, 300 threads -> 237. 512 slots: 0 for 50, 100 and 300 threads.

## Games
No game is tied to it. Same hang class as E093 (a thread at 100 % kernel time at one store); the fix itself is proven only for Ori (ml1292 comment, server_ios.c:3936-3957). Heavy engines with 100+ threads are the inferred case. Unproven.

## Off switch
```
env.MADEIRA_STUCK_SLOTS_BIG = 0
```
Read once, on the first check (`ios_stuck_nslots`). Exactly "0" gives the old 64 slots; anything else (or unset) gives 512. The first check logs `[stuck-store] ml-erE172 slots=512` (or `slots=64 (MADEIRA_STUCK_SLOTS_BIG=0)`).

ConfigCatalog note: new key `MADEIRA_STUCK_SLOTS_BIG` (default 1; "0" = old 64-slot table). The build thread regenerates the catalog.

## Cost
Static table goes from 64 x 40 bytes to 512 x 40 bytes (about 20 KB BSS). The lookup is a linear scan of the slots in use, once per thread per 100 ms pass: with 200 threads that is up to about 100k compares per pass.

## Online
Nothing to search upstream: ml1288/ml1292 are Madeira-only (the finding's online check: nothing found).

## Test
In the log: one `[stuck-store] ml-erE172 slots=512` line when the check first runs. In a heavy game that used to hang with a thread pinned in the kernel, look for `[stuck-store] ml1292 ... completed, pc+4`.

## Needs rebuild of
ntdll-unix.

## Overlap
Applies on top of out3/stuck-store-own-loop (same function, different lines: that patch adds a loop after the function and a start in the probes arm block).
