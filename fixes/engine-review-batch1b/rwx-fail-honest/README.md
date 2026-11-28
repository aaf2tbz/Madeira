# rwx-fail-honest (engine review 2026-11-28, item 8, marker ml-er8)

## What
Three error paths reported success. Now they report failure:
- **ntdll-unix, anon RWX vm_remap fails.** `mprotect_exec` now gives the pool range it just took back to the freelist and returns -1 with errno ENOMEM. Before, it returned 0.
- **ntdll-unix, anon RWX vm_protect(R+X) fails.** It now returns -1 with ENOMEM. Before, it logged the failure, registered the alias as code and returned 0. This range is **not** given back (see "Why the second path keeps its range").
- **madeira-jit.js (StikDebug / Built-in StikJIT script):**
  - An `_M` reply that is not a hex address, or that is a GDB `Exx` error, is no longer treated as an address. x0 stays 0.
  - A failed `prepare_memory_region` (it returns "") writes x0 = 0.
  - An x16 command the script does not know writes x0 = 0. It logs this once.
  - The legacy BRK 0x69 path passes x1 as the size. It passed x0.

A new helper, `ios_pool_unalloc_range(off, size)`, removes the current process's ledger entry for exactly that range. It then puts the range on the freelist with the existing `ios_pool_free_put`, under `ios_pool_lock`, with the normal reuse grace. That is what `ios_jit_reclaim_process` does at process exit.
- A range in the big-image slot keeps its ledger entry and is reclaimed at exit, as today.
- So does a range that finds the freelist full.

## Why (evidence, 0.2.180 pristine)
- **vm_remap failure returns 0, the success value.** virtual_ios.c:21251-21256: `ERR("iOS JIT: anon RWX vm_remap failed ..."); mprotect( base, size, PROT_READ ); return 0;`. The other refusals in the same block return -1/ENOMEM: :21161-21168 (alias table full) and :21184-21189 (pool EXHAUSTED).
- **vm_protect(R+X) failure is only logged.** virtual_ios.c:21258-21271 logs `ERR("iOS JIT: anon RWX vm_protect(R+X) failed ...")` and does not return. The function then registers the alias (:21318) and returns 0.
- **Which release function.** The range comes from `ios_pool_alloc_range`, which writes a ledger entry for the current PEB (virtual_ios.c:3475-3481). Only two things undo that entry today:
  - `ios_jit_reclaim_process(peb)` at process exit (virtual_ios.c:14148; the ledger walk starts at :14174);
  - the ledger removal in `ios_pool_take_freed_for_tail` (:3782-3796).
  So there was no release for a single range. The new helper copies the take_freed_for_tail removal and the reclaim's `ios_pool_free_put` call. It leaves the big-image slot to the reclaim: that slot is not a freelist range (:14288-14290).
- **Why the second path keeps its range.** After a successful `vm_remap`, `base` is mapped onto the pool range. If the range went back to the freelist, it could be handed to another image while the guest still maps it at `base`. So that path keeps the range until the process exits, as the ml630 "FAILED to register alias after remap" path already does (:21318-21331, which returns -1 without a release).
- **JS (part3-virtual-b-jit.md findings 1-3):**
  - madeira-jit.js:272-276 turns any non-empty `_M` reply into `BigInt("0x"+reply)`.
  - :279-281 logs the prepare result but never checks it.
  - :284 writes `addr` to x0 either way.
  - The x16 dispatch (:257-321) has no else branch.
  - :327 calls `prepare_memory_region(x0, x0)`.
- **The prepare return value and the size argument, checked upstream (GitHub, read, not copied; AGPL-3.0):**
  - StikDebug's `handleJITPageWrite` returns "OK", or nil (so "") after raising a JS exception (StikDebug/JSSupport/JSDebugSupport.swift, `return "OK"`; RunJSView.swift:80-82 `?? ""`).
  - StikJIT's `ScriptRunner.prepareMemoryRegion` returns "OK", or nil (so ""; Sources/ScriptRunner.swift:43, :73-).
  - StikDebug's own legacy.js calls `prepare_memory_region(x0Num, x1Num)`, which confirms that x1 is the size.
  - So the script treats only an empty reply as failure, and still accepts any other non-empty string.
  - Madeira has no copy of the StikDebug scripts in the repo (grep), and its native code issues only BRK #0xf00d (JITAllocator.c:449-472), so the 0x69 path is not used by Madeira itself.

## Games
- **Native part:** anything that asks for anonymous RWX memory through this path: .NET/Mono (tModLoader, Raft, ULTRAKILL's ml634 history), JVM (Project Zomboid), CEF/V8 launchers. *Unproven.* No log in the review shows `anon RWX vm_remap failed` or `vm_protect(R+X) failed`. The fix turns a later AV on a read-only page into a failed VirtualProtect at the cause.
- **JS part:** StikDebug/TXM devices (iOS 26-27). The review names the Requiem `Unhandled JIT SIGBUS` and KosmicKrisp start crashes as candidates. *Unproven:* no log shows an `_M` error reply.

## Off switch
```
env.MADEIRA_RWX_FAIL_HONEST = 0
```
- Read once (cached). Only the exact value "0" restores the old `return 0` on both native paths. Unset, "1" or anything else means the new behaviour.
- The JS change has no switch: the script runs inside StikDebug, which does not see Madeira's env.

**ConfigCatalog note (new key):** `env.MADEIRA_RWX_FAIL_HONEST`, category "Memory & JIT pool", bool, default "1". Note text: "On (default): an anonymous RWX request whose vm_remap or vm_protect(R+X) fails is refused (ENOMEM) and, for vm_remap, its pool range is given back. 0: reported as success, as before. Read once." The build thread regenerates the catalog.

## Online
- StikDebug upstream scripts and runtime, read on GitHub (AGPL-3.0, nothing copied):
  - https://github.com/StikDebug/StikDebug/blob/main/StikDebug/Scripts/legacy.js
  - https://github.com/StikDebug/StikDebug/blob/main/StikDebug/Scripts/universal.js (its `_M` path checks only for an empty reply, like ours did)
  - https://github.com/StikDebug/StikDebug/blob/main/StikDebug/JSSupport/JSDebugSupport.swift
  - https://github.com/StikDebug/StikJIT/blob/main/Sources/ScriptRunner.swift
- For the vm_remap failure path: nothing found in FEX-Emu, WineHQ or DXMT. Search limits: GitHub only, gitlab.freedesktop.org is blocked.

## Credit
None. No code was taken from another project.

## Test (iPad log)
- Normal runs show nothing new.
- If the kernel refuses:
  - `[jit-pool] ml-er8 anon RWX <base>+0x... vm_remap kr=N: failing the request`, then `[jit-pool] ml-er8 off=0x... size=0x... given back to the freelist`;
  - or `[jit-pool] ml-er8 anon RWX ... vm_protect(R+X) kr=N: failing the request (pool off=... kept until the process exits)`.
  The guest then sees VirtualProtect fail instead of crashing later on that page.
- From the StikDebug log:
  - `Madeira JIT: allocation FAILED (reply "E..") -> x0 = 0 (ml-er8)`
  - `Madeira JIT: prepare FAILED at 0x... -> x0 = 0 (ml-er8)`
  - `Madeira JIT: unknown x16 = N -> x0 = 0 (ml-er8, logged once)`
- A normal JIT enable still shows `allocated at 0x...` and `prepared = OK`.

## Needs rebuild of
ntdll-unix (virtual_ios.c) and the app (madeira-jit.js is a bundle resource: project.pbxproj:138 "madeira-jit.js in Resources").
