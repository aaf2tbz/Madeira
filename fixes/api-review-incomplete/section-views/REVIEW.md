# section-views-1 review (second reviewer)

**Verdict: FIX FIRST.** Two small fixes are needed before a build: a likely compile error, and an off switch that does not cover the WOW64 module. The design, the lock order and the Wine side look right.

Reviewed: `git diff` in the smv tree, compared with MetalSharp wine/0132, fex/0025 and fex/0026. Nothing was compiled.

## Findings

1. **MUST-FIX: `NtCompareObjects` is probably undeclared, so the build fails.** `InvalidationTracker.cpp:778`.
   Upstream fex/0025 had to add `extern "C" NTSTATUS WINAPI NtCompareObjects(HANDLE, HANDLE);` after `#include <winternl.h>`. Its FEX tree uses the same headers, so they do not declare it. Our port dropped that line, and nothing in the files I have declares it.
   `NtDuplicateObject`, `NtClose` and `DUPLICATE_SAME_ACCESS` are fine: upstream used them without declaring them.
   Fix: add the upstream declaration at file scope, after the includes and outside `namespace FEX::Windows`. If a header does declare it, this only adds a dllimport-redeclaration warning. Also check that the ntdll import lib that xtajit64 links against exports it. This TU is also built into the WOW64 module (see the `!ARCHITECTURE_arm64ec` branches), so both builds would break.

2. **MUST-FIX: the off switch does not cover WOW64, and Core.cpp changes there with no way to turn it off.** `Core.cpp:155`, `Module.cpp:1404`.
   `FEX_MadeiraSectionViews` lives in FEXCore and starts at 1. Only the ARM64EC `ProcessInit` clears it. The WOW64 FEXCore (32-bit games) never reads `MADEIRA_EC_SECTION_VIEWS`, so it always uses the new block placement. That covers every hot-SMC, FULL-SMC and ForceFullSMCDetection block (Escapists 2 / Mono-style SMC paths). This is untested, can't be switched off, and isn't what the README says.
   Fix: start the variable at 0 and set it to 1 in ARM64EC `ProcessInit` when the switch is not `0`. ProcessInit reads it before `InitCore` (line 1567), so nothing compiles before that. Or read the same env var in the WOW64 BTCpuProcessInit.

3. **SHOULD-FIX: `HandleDataSectionMap` makes N `NtCompareObjects` server calls while holding `IntervalsLock` exclusively.** `InvalidationTracker.cpp:767-795`.
   Every data view in the process is tracked: Chromium/CEF shared memory in the Battle.net launcher, memory-mapped asset files and similar. Each new view compares against every live view, one wineserver round trip each, and recounts in O(n^2). All of that happens while decode (`QueryExecutableRange`), protect notifications and compiles (`IsSharedSectionPage`) wait on the lock. With a few hundred views, every map stalls the JIT for milliseconds. Upstream has the same flaw.
   Fix, in this order:
   (a) Snapshot one representative handle per group under a shared lock, run the compares with no `IntervalsLock` held, then take the lock exclusively to insert. The dups stay alive because only map/unmap close them, and map/unmap run under ThreadCreationMutex. The self-shared path does not take ThreadCreationMutex, so keep the stale-close there under the lock, or skip the snapshot in that path.
   (b) Keep a per-group member count instead of `RecountSharedSectionViewsLocked`.
   (c) Cap the number of tracked views (for example 4096) and log once when the cap is hit.

4. **SHOULD-FIX: a failed `NtQuerySection` is treated as "data", including for image sections.** `signal_arm64ec.c:2634`.
   `!NtQuerySection(...)` sends the view on any failure. Wine's `get_mapping_info` asks for `SECTION_QUERY`, so mapping an image section through a handle opened without SECTION_QUERY returns ACCESS_DENIED. That view is then reported as a data view.
   If such an image is mapped twice (anti-tamper checks do this), both views join one group. That turns on per-instruction checks for the whole image and drops its code once. This is the only image-section behavior change I found (item 7).
   Fix: send only when `status == STATUS_SECTION_NOT_IMAGE`.

5. **SHOULD-FIX: the new tracker entry points have no `IntervalsLock.HeldByThisThread()` guard.** `InvalidationTracker.cpp:751, 813, 831`.
   Every existing handler that takes IntervalsLock checks this first (lines 108, 528, 593), because FEX's own work under that lock can come back as notifications. Today the data map and unmap only arrive inside `enter_syscall_callback`, so nested FEX allocations and maps are not reported. `IsSharedSectionPage` runs from GenerateIR, which never holds the lock. So no deadlock exists today, but nothing enforces it.
   Fix: return early (map/unmap) or return false (`IsSharedSectionPage`) when `IntervalsLock.HeldByThisThread()`. It costs one load.

6. **SHOULD-FIX: possible lock-order inversion on FEX-internal maps.** `Module.cpp:2219-2222`.
   If FEX itself maps a data view with InSyscallCallback clear while it holds CodeInvalidationMutex exclusively, the non-self-shared branch takes ThreadCreationMutex after CodeInvalidationMutex. That is the [flush-own-lock] inversion. I found no such map: the disk cache uses `UnixLib::MapFile`, not NtMapViewOfSection.
   Fix (cheap hardening): if `CTX->GetCodeInvalidationMutex().IosHeldExclusiveByThisThread()`, take the `NoInvalidate=true` path with no ThreadCreationMutex.

7. **NIT: Wine and FEX parse the switch differently.** `signal_arm64ec.c:2620` requires exactly `"0"`. `Module.cpp:1405` checks only the first character, so `"00"` turns FEX off but leaves Wine on. This is harmless: FEX then ignores the calls. Use one rule anyway.

8. **NIT: the second Core.cpp ternary relies on two types matching.** `Core.cpp:1319`: `FEX_MadeiraSectionViews ? CodeWasChangedBlock : CurrentBlock` needs the return type of `CreateNew*` and the return type of `GetCurrentBlock()` to have a common type. Both are almost certainly `Ref`, and upstream passes `CodeWasChangedBlock` to the same function. An if/else, or `Ref Prev = ...`, avoids the question.

9. **NIT: a missed unmap leaks the section.** An unmap from a thread without ThreadState returns early in `NotifyUnmapViewOfSection` (pre-existing). The dup handle then keeps the section, and its pagefile memory, alive until an overlapping map evicts the entry. Consider evicting on NtFreeVirtualMemory MEM_RELEASE over the range, or accept this and log a counter.

10. **NIT: version skew crashes.** New Wine with an old xtajit64 sends `Unk1 != NULL`, and old FEX calls `HandleImageMap` on a data view: `RtlImageNtHeader` returns NULL and FEX crashes. Ship both halves together, which the IPA already does. Say this in the README.

## Checked and fine

- **IntervalsLock re-entrancy:**
  - `IsSharedSectionPage` takes the lock shared from GenerateIR, which holds CodeInvalidationMutex shared. That is the same order as `HandleProcessExecuteFlagsChange` (Code, then Intervals).
  - No caller of `IsHotSMCCodePage` holds IntervalsLock. `QueryExecutableRange` releases it before GenerateIR.
  - Vector growth, `NtCompareObjects` and the dup all run inside `enter_syscall_callback`, so nested FEX allocations are not reported. `NtCompareObjects` and `NtDuplicateObject` are plain `DEFINE_SYSCALL`. `NtClose` is wrapped but only touches the chrome-ipc table, and it runs outside the lock.
  - `InvalidateIntervalInternal` runs after IntervalsLock is released, as the existing code requires.
- **ThreadCreationMutex and invalidation:**
  - ThreadCreationMutex is taken before CodeInvalidationMutex, the documented order.
  - The self-shared path takes neither lock exclusively, and `NoInvalidate` skips the exclusive take, so there is no self-wait.
  - Race with a compile that is already running: the exclusive invalidation waits for that compile to insert its block, then drops it.
- **Unmap:** runs in the Before phase under ThreadCreationMutex. The view is found by any address inside it.
- **Wine:**
  - The data notify's return value is ignored, so it never unmaps the view or changes the status.
  - A NULL offset becomes 0. The offset is only logged.
  - `*size_ptr` is the size after the map, and the call only happens after a successful map.
  - Maps into another process are not sent (`is_cur` gate), the same as upstream.
  - The image path still passes `Unk1 = NULL`, and no other caller passes a handle.
  - Image sections mapped without ArbitraryUserPointer: NtQuerySection succeeds and returns early, so they are unchanged, apart from finding 4.
- **Before ProcessInit:** a data view that arrives before the trackers exist returns SUCCESS and is not queued. This is correct: queuing it would run `HandleImageMap` on data.
- **Core.cpp:**
  - `CurrentBlock` is in scope (one line above).
  - New block order: Current, CodeWasChanged, NextOp, then the next instruction's CodeWasChanged2 and NextOp2. Both CondJump targets are explicit, so only the layout changes. Upstream fex/0026 is identical.
  - With the switch at 0 the code is the old code exactly.
  - The `extern "C"` definition is at file scope, before `namespace FEXCore::Context`, and matches the declaration in Module.cpp.
- **Off switch on ARM64EC:**
  - Wine stops before calling NtQuerySection, and nothing is sent apart from one log line.
  - `IsHotSMCCodePage` short-circuits on the flag, and the new `if`/`return` is equivalent to the old return.
  - The env var is read in ProcessInit before `InvalidationTracker.emplace` (line 1586) and before `InitCore`.
- **Header:** `HANDLE` and `ULONG` come from the includer, as the existing methods already assume. `std::pair` comes in through `<unordered_map>`/`<utility>`, and `<vector>` is added.
- **Grouping:** `NtCompareObjects == 0` (STATUS_SUCCESS) means the same object. The dup is opened with the same access, is not inheritable, and is closed on unmap or eviction.

## Fixes applied (Nov 22, author; patch regenerated, not re-reviewed)
- MUST-FIX 1: `extern "C" NTSTATUS WINAPI NtCompareObjects(HANDLE, HANDLE);` added after `#include <winternl.h>`. FEX/Source/Windows/Defs/ntdll.def in 0.2.82 exports NtCompareObjects, NtDuplicateObject and NtClose.
- MUST-FIX 2: `FEX_MadeiraSectionViews` now starts at 0. ARM64EC ProcessInit (in the FEX_IOS_HOST block, before InitCore) sets it to 1 unless MADEIRA_EC_SECTION_VIEWS=0. WOW64 keeps the old block placement.
- SHOULD-FIX (image as data): Wine sends a data view only when NtQuerySection returns STATUS_SECTION_NOT_IMAGE.
- SHOULD-FIX (guard): HandleDataSectionMap, HandleDataSectionUnmap and IsSharedSectionPage return early when IntervalsLock.HeldByThisThread().
- Not changed: the O(n) NtCompareObjects per map (listed under Limits in README); the FEX-maps-a-data-view-under-exclusive-lock case (no such map found).
- License: **AGPL** (MetalSharp-Wine wine/0132, fex/0025, fex/0026). Post this build's source.

## Second review (Claude API, Nov 28 2026)
Independent pass by claude-opus-5-5 (adaptive thinking) from the patch, README/REVIEW and excerpts of the 0.2.180 source. It had no compiler and no device, so 'unproven' means not shown by the text it saw. Its source excerpts were incomplete for Wine/FEX/build files, so 'applies' claims are replaced by the real `patch --dry-run` result below.
Apply check (patch --dry-run on merged 0.2.180 tree): section-views-1.patch: FAIL: already applied/reversed Hunk #2 FAILED at 1304. | Hunk #3 FAILED at 1316. | 2 out of 3 hunks FAILED | Hunk #2 FAILED at 1154. | Hunk #3 FAILED at 1393. | Hunk #4 FAILED at 2177. | Hunk #5 FAILED at 2253. | 4 out of 5 hunks FAILED
**Likely ALREADY IN 0.2.180** (reverse-apply detected): confirm and drop from the queue.
Verdict: INCOMPLETE (model ran out of output tokens; partial text below, unverified).
```json
{
  "verdict": "FIX_FIRST",
  "applies_to_0_2_180": "unproven",
  "off_switch": "present",
  "blockers": [
    {
      "what": "The patch was written against 0.2.82, not 0.2.180. None of its five target paths exist in the 0.2.180 excerpts. The queue notes refer to these files without the `FEX/` and `wine/` prefixes, so the patch paths likely do not match the 0.2.180 tree. Context lines such as the pfaf-keep-2 log line and the ml183 comment cannot be checked.",
      "evidence": "README: \"Base: **0.2.82 source** (= 0.2.81 + dr-pass + pfaf-keep-2 + the rest of 0.2.82). Applies cleanly there.\" Excerpts: \"### wine/dlls/ntdll/signal_arm64ec.c: NOT FOUND in 0.2.180 source\". Queue: \"Source/Windows/ARM64EC/Module.cpp\" and \"pb/dlls/ntdll/signal_arm64ec.c\".",
      "fix": "Rebase onto a clean 0.2.180 tree with the correct path prefixes. Report any rejected hunks before this goes back into the queue."
    },
    {
      "what": "The feature is on by default for every ARM64EC game, including Black Ops 3 and Overwatch 2. It changes Core.cpp block placement for every hot-SMC, FULL-SMC and forced-SMC block. It also adds extra server calls on every data-section map: one NtQuerySection in Wine, then NtDuplicateObject plus up to N NtCompareObjects in FEX. Nothing has been compiled or device-tested.",
      "evidence": "Module.cpp: \"FEX_MadeiraSectionViews = (SectionViews && SectionViews[0] == '0') ? 0 : 1;\". Wine: \"buffer[0] == '0') ? 1 : 2;\". README: \"Status: WRITTEN Nov 22. NOT compiled, NOT device-tested.\" and \"Not re-reviewed.\"",
      "fix": "Make it opt-in: default 0 in both Wine and FEX. Set env.MADEIRA_EC_SECTION_VIEWS = 1 only in the OW2 per-game config. Compile on the laptop and run the BO3 and OW2 golden runs before any default change."
    },
    {
      "what": "Review should-fix 3 was not applied. The tracker makes N wineserver NtCompareObjects calls while holding IntervalsLock exclusively. Every data view in the process is tracked, with no cap and an O(n^2) recount. This is a likely stall source in the Battle.net/CEF launcher, which the OW2 golden path uses.",
      "evidence": "\"std::unique_lock Lock(IntervalsLock);\" followed by \"if (NtCompareObjects(View.Section, Dup) == 0) {\" and \"RecountSharedSectionViewsLocked();\"",
      "fix": "Snapshot one handle per group under a shared lock, compare without the lock, then insert under the exclusive lock. Keep a per-group member count instead of the full recount. Cap tracked views (for e
