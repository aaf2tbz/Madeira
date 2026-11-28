# fault-handler-safe-reads (engine review E190, E191, E189 reads, E327; markers ml-erE190 / ml-erE191 / ml-erE189 / ml-erE327)

Patch: `fault-handler-safe-reads.patch`, against pristine 0.2.180. Apply with `patch -p1` from the Madeira root. File: `build/ntdll-unix/signal_arm64_ios.c`.

## What
Several fault-handler log lines read code words, the TEB or the FEX CPU area with plain loads. In the BSD SIGSEGV/SIGBUS handlers a fault in such a load is a nested signal that is blocked (no SA_NODEFER), so the app dies with no line. On the Mach exception thread (wine-x18-exc) the fault goes to the task port that only that thread serves, so the app freezes with no line. ml982 already converted three such reads. This patch adds two small helpers, `ios_er_rd32` / `ios_er_rd64` (mach_vm_read_overwrite, 0 when unreadable) and uses them at these sites:
- BSD segv_handler: [state-restore] insn at pc (:12728); the `f_insn` read at pc that runs for every SIGSEGV with pc >= 4 GB (:12775), the important one for a wild jump to an unmapped pc; the [x18-decline] window w[-16..4] (:12783-12790); `branch@(lr-4)` in the dump (:13524).
- bus_handler: `bus_insn` / `bus_branch_insn` (:15641-15642); `insn@LR-4` (:15741).
- Mach thread: the per-fault `cpuarea` / FEX state / rip chain that runs on every unhandled fault before any rate limit (:7142-7145, E191); the [x18-decline] window w[-16..4] (:4364-4376, E191); the [stack-ovf] TEB reads (:10906-10908, E189); [av-detail] (:10538-10547, E327) now uses the faulting thread's `teb` (picked by stack containment at :10137-10175) instead of `NtCurrentTeb()`, which on the exception thread is that thread's own TEB, and reads the CPU area and guest registers safely.

## Not done (left for a later batch)
- The SEGV dump arrays p[-3..3] (:13368, :13500), :13579, :13600 (EcCodeBitMap index from x11), :13613-13633, :13667; bus_handler :15852, :15955; Mach-thread :2801-2820 (ios_x18_signed_load), :4405 (x18-emul3), :7529-7533, :7666-7672, :8017-8020, :8302 (from E190/E191). These are inside rarer dump paths.
- E189's port change (give the exception thread its own thread-level port) is not done: Mach tries the thread port, then the task port, so a NULL thread port still lands on the same task port. It needs a design.

## Why (evidence, 0.2.180 source)
- :12775 `uint32_t f_insn = ((uintptr_t)pc >= 0x100000000ULL) ? *(uint32_t *)pc : 0;`
- :12813-12815 (same file's own rule) "Read through mach_vm_read_overwrite, never a raw deref: pc may sit near the start of its mapping and a fault inside this handler would recurse."
- :15641 `uint32_t bus_insn = bus_pc_ok ? *(uint32_t*)bus_pc_val : 0;`; :15741 `if (lr_val >= 4) insn_lr_m4 = *(uint32_t *)(lr_val - 4);`
- :7142 `void *cpuarea = *(void**)(teb_q + 0x1788);`
- :10538 `TEB *t = NtCurrentTeb();` inside ios_mach_deliver_guest_exception_inner (starts :10108), which runs on the exception thread; `TEB *teb` at :10124 is the faulting thread's.
- :2664-2694 ml982 `ios_fault_read_insn` (:2670-2671): "a fault taken HERE waits on this same handler and the process stops dead".
- That any of these reads has faulted in a run is unproven: such a death leaves no line to quote.

## Games
None tied by a log. Any game that dies or hangs with no final line after a wild jump (the black-window / silent-exit cases). Unproven.

## Off switch
```
env.MADEIRA_FAULT_SAFE_READS = 0
```
`0` restores the plain loads (and NtCurrentTeb() in [av-detail]). Unset or `1` = on (default). Read once, cached.
**ConfigCatalog:** new key MADEIRA_FAULT_SAFE_READS (ntdll-unix, default on). Regenerate the catalog.

Online: findings.json online check: upstream Wine handles faults inside the ARM64 signal handler (https://github.com/wine-mirror/wine/commit/60eb37c6b, https://github.com/wine-mirror/wine/commit/5a68254c1); Madeira's raw reads bypass that. Nothing found for the Mach thread case. Not re-searched in this batch.

Credit: none (own code).

## Test (iPad log)
- Normal runs: no new lines; `BUS #n ... insn=0x...`, `[x18-decline]`, `[av-detail] ml613` look as before.
- A wild jump to an unmapped pc: the SIGSEGV path continues past the f_insn read (insn reads as 00000000) and prints its usual dump instead of the process ending with no line.
- `[av-detail]` regs now belong to the faulting thread (`regs=1` with rcx/r8 that match the guest crash).

## Needs rebuild of
ntdll-unix.
