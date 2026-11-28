# ec-thread-term-keep (engine review item 6, marker ml-er6)

## What
When one 64-bit (ARM64EC) thread ends another thread, FEX no longer frees the victim's JIT state on iOS. It keeps it, as the 32-bit (WOW64) module already does (ml1200). It also takes the victim out of the code-buffer sweeper, because the sweeper would otherwise keep reading memory that ntdll frees when the victim's TEB goes away.

Patch: `ec-thread-term-keep.patch`. It changes one file, `FEX/Source/Windows/ARM64EC/Module.cpp`: a new helper `IosEcTermKeep()` and one early-return block in `ThreadTerm`. Both are under `#ifdef FEX_IOS_HOST`. Apply from the Madeira root with `patch -p1`.

## Why (evidence, 0.2.180 source = scratchpad/src/Madeira)
- `FEX/Source/Windows/ARM64EC/Module.cpp:3830-3836`: for `!Self` it calls `NtSuspendThread(*ThreadDup, NULL);` and then `NtGetContextThread`. After that the code frees the victim's state: `:3880 delete GetFrontendThreadData(ThreadState);`, `:3885 FEX::Windows::CallRetStack::DestroyThread(ThreadState);` and `:3893 CTX->DestroyThread(ThreadState);`.
- On iOS that suspend does not stop the thread. `build/wineserver/mach_ios.c:530`: "OPT-IN (MADEIRA_REAL_SUSPEND=1) and default-off". `ARM64EC/Module.cpp:2960` says the same: "on iOS a 'suspended' thread can still be running unless MADEIRA_REAL_SUSPEND=1".
- WOW64 hit this exact bug and returns early: `FEX/Source/Windows/WOW64/Module.cpp:1691-1703` ("on iOS the suspend above does not stop the thread ... so freeing its JIT state here is a use-after-free ... Leave the state alone: the victim dies at its next server request").
- Part1 finding 1 (`plans/engine-review-2026-11-28/parts/part1-fex.md:22-28`) describes the same gap.

### The sweeper slot (part1b finding 11, the ARM64EC side)
- It applies here, and it is worse than on WOW64. ARM64EC registers `&CPUArea.Area->InSimulation` as the slot's InSim pointer (`ARM64EC/Module.cpp:3773`). The sweeper reads it with `if (*Snap[i].InSim != 0)` (`FEXCore/Source/Interface/Core/CPUBackend.cpp:648`).
- That CPU area is the emulator-stack allocation (`build/ntdll-unix/thread_ios.c:1786-1792`, `cpu_area = stack.DeallocationStack; ... teb->ChpeV2CpuAreaInfo = cpu_area;`). ntdll frees it when the dead thread's data is freed (`build/ntdll-unix/virtual_ios.c:30793-30797`, `NtFreeVirtualMemory( ..., &teb->ChpeV2CpuAreaInfo, ... MEM_RELEASE )`).
- If the slot were kept, as WOW64 keeps it, the sweeper would read freed memory after the victim dies. On WOW64 that is safe, because its InSim pointer is in the kept frontend data (`IosSweepRegisterThreadEx(Thread, &TD->IosInSim, ...)`, WOW64/Module.cpp:1662).
- So the keep branch calls `IosSweepUnregisterThread` on the victim. It holds no lock at that point, which `CPUBackend.cpp:502-505` requires. Dropping the slot also means it does not count against the 512-slot cap (`CPUBackend.cpp:527`).
- Known cost: the victim keeps its `CurrentCodeBuffer` reference, so the code generation it held when it was ended is never released (inferred from `CPUBackend.cpp:454-484`, ml460/ml1106). That is memory, not a crash. Keeping the slot would be a possible crash in the sweeper instead.
- The upstream path is unchanged when `MADEIRA_REAL_SUSPEND=1` (a real Mach hold), when the switch is 0, when the thread is not in `Threads` (the old REGISTRY-MISS path still runs), and when a thread ends itself.

## Games
These ties are inferred, not proven: any 64-bit game that calls TerminateThread on a running worker (anti-cheat or launcher watchdogs, engine shutdown). Part1 names BO3 self-quit, Halo MCC exit, Raft 0xC0000005 and Fallout 4 0xC0000005 as candidates. No log line ties a crash to this path.

## Off switch
```
env.MADEIRA_EC_TERM_KEEP = 0
```
It is read once, on the first ThreadTerm. "0" restores the old free. Unset or any other value keeps the new behaviour. `env.MADEIRA_REAL_SUSPEND = 1` also turns it off, because then the suspend is real.

ConfigCatalog note: new key `env.MADEIRA_EC_TERM_KEEP` (source FEX/Source/Windows/ARM64EC/Module.cpp, category FEX). Default on, "0" = free the other thread's FEX state as before. The build thread regenerates the catalog.

## Online
I searched for an upstream ARM64EC TerminateThread fix and found nothing. Searched: "FEX-Emu ARM64EC ThreadTerm TerminateThread suspend use-after-free" (results: https://github.com/FEX-Emu/FEX/releases, https://fex-emu.com/FEX-2605). Upstream FEX #6131 is noted in pending-prs/fex-upstream-notes.md as not ported, per part1:28. gitlab.freedesktop.org (Mesa) is blocked from here and is not relevant to FEX.

## Credit
None. It ports Madeira's own WOW64 ml1200 logic. No code from another project. Not BCD.

## Test (iPad log)
- Once per process: `[thread-term] ml-er6 keep-other-thread-state on` (or `off (MADEIRA_EC_TERM_KEEP=0)` / `off (MADEIRA_REAL_SUSPEND=1)`).
- Each cross-thread end, for the first 32 and then every 256th: `[thread-term] ml-er6 #N TID 0x... terminated by TID 0x...: its FEX state is kept`.
- With the patch on, `[thr-term] rev=ml435 CROSS-TERM` should no longer appear. It still appears with the switch at 0.
- Watch for `[gen-sweep]` pinned-generation growth in long sessions with many kept threads.

## Needs rebuild of
FEX (ARM64EC module, libarm64ecfex / xtajit64).
