# segv-loop-addr (engine review E035, marker ml-erE035)

Patch: `segv-loop-addr.patch`, against pristine 0.2.180. Apply with `patch -p1` from the Madeira root. File: `build/ntdll-unix/signal_arm64_ios.c` (ntdll unix, iOS BSD SIGSEGV path only).

## What
The BSD-path loop guard in segv_handler ("SEGV LOOP FATAL") counted a run of faults by **pc only**. It never restarted the run when the fault address changed, or when an exception was delivered to the guest in between. On the 5th repeat it skips the faulting instruction and writes 0xDEAD0001 into x0, which is guest rcx in JIT code. With this patch a run means the same pc, the **same fault address**, and **no guest exception delivered on this thread** since the last fault. A real no-progress loop (same pc, same address, nothing delivered) still ends after 5 repeats, exactly as before. Each restart prints one `[segv-loop-addr]` line, first 4 only.

## Why (evidence, 0.2.180 source)
- signal_arm64_ios.c:13769 `if (this_pc == *lastp)` is the only test on the run. The fault address is not compared.
- :13823-13827 `"SEGV LOOP FATAL: pc=%p addr=%p after %d repeats, forcing thread exit"` then `REGn_sig(0, context) = 0xDEAD0001;` with `PC_sig(context) + 4`.
- The guard runs before `virtual_handle_fault` (:13871), and nothing resets it after a handled fault or a delivered exception.
- :306 (segv-loop-thread comment, OW2): `"SEGV LOOP FATAL" -> x0 (guest rcx) = 0xDEAD0001 -> the game wrote to DEAD0211 and died.`
- The Mach path already learned this. :7200 (ml876) says `(page,pc) 50x is therefore NOT "zero progress"`. It keys its run on the address, and it restarts the run on delivery through `ios_guest_deliv_seq` (:3159). The BSD path bumps that same counter on every delivery: setup_raise_exception, :9853 `ios_note_guest_delivery( (uint64_t)pthread_mach_thread_np( pthread_self() ) )`. This patch reads that counter. It adds no new counter.

## Games
- Overwatch 2 / Battle.net: the guard is recorded killing it (:306, segv-loop-thread README). segv-loop-thread (already in 0.2.180, :302-322) made the count per thread. One OW2 thread could still hit FEX's deliberate fault (pc ...598, addr 0) 5 times in a row. If each of those is delivered to the guest, this patch restarts the run every time. **Inferred**: I read no log showing whether those faults are delivered or handled.
- Project Zomboid, Unity/.NET games (a caught null-check trap at one pc, or a stack probe touching new pages from one pc): **unproven**. No log ties a SEGV LOOP FATAL to them.

## What it does not do
The finding also suggested never "skip and plant" for a JIT-pool pc, and delivering c0000005 instead. That is **not done**. It would change the path to go straight to setup_exception, which is a larger change. With the correct key, the guard fires only on a real no-progress loop, where the old last resort still applies.

## Off switch
```
env.MADEIRA_SEGV_LOOP_ADDR = 0
```
`0` restores the pc-only run. Unset or `1` means on (the default). The value is read once and cached. It works with both existing modes: MADEIRA_FAULT_GUARD_RATE=1 and segv-loop-thread's per-thread slots (MADEIRA_SEGV_LOOP_SAME_THREAD).
**ConfigCatalog:** new key MADEIRA_SEGV_LOOP_ADDR (ntdll-unix, default on). Regenerate the catalog.

Online: searched WineHQ lists and the web for a pc-keyed segv loop guard / stack probe false positive; nothing found (results were only generic Wine guard-page patches, e.g. https://www.winehq.org/pipermail/wine-patches/2016-April/149277.html, not this guard).

Credit: none (own code, no third-party code).

## Test (iPad log)
- Pass: `[segv-loop-addr] ml-erE035 pc=... addr=...: new fault address|exception delivered ... the run starts over` where an older build printed `SEGV LOOP FATAL` for the same pc. No `x0 ... dead0001` / `DEAD0211` writes follow.
- Still expected: a genuine loop prints `SEGV LOOP DETECTED` (3) then `SEGV LOOP FATAL` (5) with one fixed `addr=`.
- OW2: no `SEGV LOOP FATAL: pc=0x...598`.

## Needs rebuild of
ntdll-unix.

## Overlap with pending-prs
- segv-loop-thread: already in 0.2.180 (source :302-322, :13762-13768). This patch builds on it and does not duplicate it.
- bo3-stp-sd-emul touches the same file at other lines (~870, ~5500). It applies together with this patch (hunks offset +23, no fuzz).
- No batch-1 patch touches this file.
