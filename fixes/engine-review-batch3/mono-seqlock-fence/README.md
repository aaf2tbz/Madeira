# mono-seqlock-fence (engine review E014, marker ml-erE014)

## What
The Mono bridge's alias table is a sequence lock: a record is valid only when its generation is odd and the same before and after the reader reads the fields. The memory fences that make this safe were missing on both sides:
- Readers (FEX, both modules): the three field loads could move past the second generation load. A record caught mid-update could then pass the "G1 == G2" check.
- Writer (ntdll-unix, update path): the two field stores could become visible before the "-> even" generation bump. A reader could then see new fields with the old odd generation on both samples.

The patch adds one acquire fence in each reader and one release fence in the writer. Each fence is in the standard seqlock place (where Linux puts smp_rmb and smp_wmb). Nothing else changes.

Patch: `mono-seqlock-fence.patch` (apply from the Madeira root with `patch -p1`). Files:
- `FEX/Source/Windows/ARM64EC/IosJitAlias.cpp` (reader, xtajit64)
- `FEX/Source/Windows/WOW64/IosMonoBridge.cpp` (reader, xtajit)
- `build/ntdll-unix/virtual_ios.c` (writer, `ios_mono_alias_publish` update path)

## Why (evidence, pristine 0.2.180)
- Reader, ARM64EC: `FEX/Source/Windows/ARM64EC/IosJitAlias.cpp:235` `const uint32_t G1 = __atomic_load_n(&B->aliases[i].generation, __ATOMIC_ACQUIRE);`, then plain loads of `guest_rx`/`size`/`host_rw` (:239-241), then `:242` `const uint32_t G2 = __atomic_load_n(..., __ATOMIC_ACQUIRE);`. An acquire load only keeps LATER accesses after it, so it does not stop the three loads above from moving below it.
- Reader, WOW64: `FEX/Source/Windows/WOW64/IosMonoBridge.cpp:80` (G1) and `:87` (G2). The code is the same.
- Writer: `build/ntdll-unix/virtual_ios.c:5287` `__atomic_add_fetch( &b->aliases[i].generation, 1, __ATOMIC_RELEASE );   /* -> even, readers miss */`, then plain stores to `host_rw`/`size` (:5288-5289), then the "-> odd" bump (:5290). A release RMW keeps only EARLIER accesses before it, so the following field stores may become visible before the even value. The reader fence alone does not cover this, which is why the writer is in the patch too.
- Callers: `FEX/FEXCore/Source/Utils/ArchHelpers/Arm64.cpp:430` `IosMonoResolveRW(Addr, Size ? Size : 16)` and the declaration at `FEXCore/Source/Interface/Core/Core.cpp:1744`.
- Host compile of the patched functions for aarch64 at -O2 (see REVIEW.md): the readers now emit `dmb ishld` between the field loads and the G2 `ldar`. The writer emits `dmb ish` between the "-> even" `stlxr` loop and the `stp` of `host_rw`/`size`.

Not changed: the first-publish path (`virtual_ios.c:5295-5299`). It stores the fields and then does a release store of generation 1, which is already correct. The retire path (:5310-5311) is a single bump. The linear 4096-entry scan the finding mentions is left alone (performance, not correctness).

## Games
Raft and R.E.P.O. (Mono/Unity) are on the finding. Inferred and unproven. The race cannot be logged, and no Raft or R.E.P.O. log has an `[atomic-anon]` or `[mono-bridge] ... ACTIVATED` line (findings.json E014 log verdicts). If the race happens, the effect is a Mono backpatch write going to a wrong or stale RW alias. That needs an alias update for the same guest_rx to race a backpatch.

## Off switch
None, on purpose. The change is three memory fences and nothing else. In any run without the race the results are the same. The reader runs in FEXCore's backpatch path (`Arm64.cpp:430`), where an env read would add a branch on every backpatch and no "old behaviour" is worth keeping. This is a judgement call on rule 3: if the second review wants a switch anyway, the ntdll-unix writer is the one place it could go cheaply.

## Online
Online: nothing found (searched FEX seqlock / fence / IosMonoResolveRW; FEX-Emu #6127 is MonoHacks stale code, not this; the bridge is Madeira-local code). Background only, no code copied: the Linux seqlock pattern (write_seqcount_begin/end use smp_wmb, read_seqcount_retry uses smp_rmb).

## Credit
None (no code from other projects).

## Test
No new log line. On the iPad, a Mono game should run exactly as before. Watch the `[mono-bridge]` counters (n_alias_miss, n_activated) in Raft / R.E.P.O. logs: they should not change. This fix cannot be shown by a log, only by not crashing in a rare race.

## Needs rebuild of
FEX (both xtajit64.dll and xtajit.dll) and ntdll-unix.

## ConfigCatalog
No new env key.
