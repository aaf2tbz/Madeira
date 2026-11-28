# section-views (Overwatch 2 fix 3), rev=section-views-1

Patch: `section-views-1.patch` (git diff, paths `FEX/...` and `wine/...`).
Base: **0.2.82 source** (= 0.2.81 + dr-pass + pfaf-keep-2 + the rest of 0.2.82). Applies cleanly there.
Off switch (one line in the game's config):

```
env.MADEIRA_EC_SECTION_VIEWS = 0
```

Status: WRITTEN Nov 22. NOT compiled, NOT device-tested.

**AGPL**: parts are copied from MetalSharp-Wine (AGPL-3.0). A build that carries this patch must have its source posted (we already post source zips with each nightly).

## Why (proven in 0.2.82 log e96c1a86)

Overwatch_loader.dll (base 0x70EA220000, size 0x2440000) re-maps itself as a pagefile-backed (data) section: one RW copy plus RX copies at its own base. None of these views reach the emulator:

- `[map-notify] SKIP (no ArbitraryUserPointer) addr=00000070D0DC0000 size=0000000002440000` (the RW copy, the full image size)
- `[map-notify] SKIP (no ArbitraryUserPointer) addr=00000070EA230000 size=0000000001D80000` (code)
- more SKIPs at 70EA220000 (+0x10000), 70EBFB0000 (+0x80000), 70EC030000 (+0x110000)

The two copies share the same memory. A write through the RW copy changes code that FEX already translated from the RX copy, and FEX sees no fault and no protection change for it. FEX's write-trap only protects the RX view's own address, so the old translation keeps running. The C0000420 that ends the run is at Overwatch_loader.dll+0x441960, inside the code copy.

That a stale translation causes this specific crash is **unproven**: it fits the log, and MetalSharp's commit message describes exactly this protector pattern ("decrypts its code into one view of a section and runs it from another ran old code and crashed").

## What it does

1. **Wine** (`signal_arm64ec.c`): new `ios_notify_data_section_view()` runs before the existing `notify_map_view_of_section()` in NtMapViewOfSection and NtMapViewOfSectionEx. For a DATA section (NtQuerySection says it is not an image), it calls `NotifyMapViewOfSection(handle, addr, offset, size, alloc, prot)`. Image maps and all existing paths are unchanged (map-exec-view still runs). It logs `[section-views] rev=section-views-1 on` once, plus up to 32 `[section-views] data view ...` lines.
2. **FEX** `NotifyMapViewOfSection`: a non-NULL section handle means a data view. It goes to `InvalidationTracker::HandleDataSectionMap` and is never queued or treated as an image. It always returns STATUS_SUCCESS, so Wine never unmaps the view. If the thread already holds the compile lock shared (the madeira-bcd self-shared case), the view is recorded with no ThreadCreationMutex and no invalidation.
3. **FEX InvalidationTracker**: keeps a list of data-section views. Views of the same section are grouped with NtCompareObjects on a duplicated handle. When a second view of a section appears, code already translated from the group is dropped once. Unmap removes the view. It logs up to 32 `[section-views] view ... SHARES its section ...` lines.
4. **FEX**: `IsHotSMCCodePage` also returns true for a page in a shared view. Blocks from those pages then check their bytes before every instruction, the same path our hot-SMC pages already use (Core.cpp HotSMCBlock, MTRACK mode). Nothing is write-protected, so system calls that write to the views behave as before. The pool-copy alias address is checked too.
5. **FEX Core.cpp** (MetalSharp fex/0026): the code-changed block is placed right after the current block, not at the end of the block list. The old way walked every block, which made fully checked big blocks quadratic to compile. Behind the same switch (`FEX_MadeiraSectionViews`).

## Credit and licenses

- MetalSharp-Wine, Avery Felts, **AGPL-3.0**: patches/wine/0132 (data-view notification, idea and call shape), patches/fex/0025 (HandleDataSectionMap/Unmap, NtCompareObjects grouping, recheck; adapted to our OwnedSharedMutex and hooked into our hot-SMC path instead of a new Frontend flag), patches/fex/0026 (block placement). https://github.com/metalsharp/MetalSharp-Wine
- GameNative FEX patch 0001 (Dmage22, non-image view tracking) and 0003 (BTCpu64NotifyNonImageViews): same idea, read only, no code taken. FEX is MIT.
- proton-wine #47 commit 1ebfd5c: same idea, read only.

## Sources checked (rule 14 and the standing source lists)

- BCD: ideas-only check. A search of plans/bcd-ideas-2026-11-19.md for section, view, alias and SMC finds nothing on section views (only "bigger alias table" and the invalidation walk, both unrelated). Nothing copied.
- plans/game-sources-sweep-2026-11-21.md: FEX tracker (#6099 C0000420 after int3 stepping), Wine/Proton trackers, CrossOver/GPTK notes, ProtonDB OW2 (works on Proton x86, so no x86 Wine fix exists for this; the gap is ARM64EC-only).
- plans/similar-projects-2026-11-22.md: GameNative (FEX 0001/0003), MetalSharp (wine 0132/0133, fex 0024-0027), proton-wine #47, DroidDeck/WineMetalGL (nothing on this).
- Online: MetalSharp-Wine and GameNative patch sets cloned from GitHub. 0024 (execute-fault byte) is already covered by our MADEIRA_EXEC_FAULT_CODE path. 0027/0133 (debug registers) are covered by dr-pass.

## Limits

- Only works in MTRACK SMC mode (the default). In FULL mode everything is checked anyway.
- Code in shared views runs slower, because every instruction is checked. This applies only to views whose section has a second view mapped.
- If Wine maps a data view while this thread holds the compile lock, code translated earlier from the other views is not dropped; only new compiles get the checks. This is logged.

## Test

Overwatch 2 with the usual Battle.net config. Look for `[section-views] rev=section-views-1 on` (Wine) and `xtajit64 on`, then `view 0x70... SHARES its section`. Check whether the C0000420 at loader+0x441960 moves or goes away, and whether OW lives past ~20 s.
- Each new data view costs one NtCompareObjects server call per tracked view, made under IntervalsLock. With many views (CEF shared memory in Battle.net) this could slow decode while maps happen. Watch the launcher for stalls.

After review: both must-fixes and two should-fixes applied (see REVIEW.md "Fixes applied"). Not re-reviewed.
