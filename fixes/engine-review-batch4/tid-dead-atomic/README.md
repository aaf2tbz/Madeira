# tid-dead-atomic (engine review E179, marker ml-erE179)

## What
The "this thread id is dead" bitmap is updated with atomic read-modify-write operations instead of plain `|=` / `&=`, so one thread can no longer undo another thread's bit in the same byte.

## Why
- Pristine 0.2.180 build/ntdll-unix/virtual_ios.c:8888 `static unsigned char ios_tid_dead[8192];`, :8892 `... |= (1u << (tid & 7));` in ios_thread_died, :8904 `... &= ~(1u << (tid & 7));` in ios_thread_alive. Eight tids share a byte; no lock.
- ios_thread_died runs on every thread exit (thread_ios.c:1283-1284). ios_thread_alive runs on the steer path (virtual_ios.c, all3 :36374), which per the comment above ios_steer_reclaim_dead "does NOT hold the virtual mutex".
- A lost clear makes a live thread read as dead; ios_steer_reclaim_dead (all3 :9194-9205) then releases its steered arena. The ml181 comment (:8895-8902) says those arenas hold FEX's CpuStateFrame and that freeing one under a running thread "produces exactly the STATE==0 faults". The race itself is inferred for the device; the host test below reproduces lost bits with separate load/store code.

## Games
No reported game is tied to it (findings.json: games []). It is a memory-corruption class bug on the FEX-band steer path, which thread-heavy 64-bit sessions (Steam CEF, launchers) reach. Unproven.

## Off switch
None. The change keeps the exact same results and only makes each update atomic (same precedent as slot-reuse's always-on hold-release mutex). Nothing to switch back to that would be useful.

## Online
General reference only: Linux kernel atomic vs non-atomic bitops, https://docs.kernel.org/4.18/core-api/atomic_ops.html. Nothing Madeira/FEX-specific found.

## Test (iPad log)
Nothing new is logged. Look for the absence of `[steer]` reclaim lines that free an arena of a thread that keeps running (STATE==0 faults right after a steer reclaim).

## Needs rebuild of
ntdll-unix
