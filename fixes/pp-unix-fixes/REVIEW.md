# REVIEW: pp-unix-fixes (Wine/iOS-side fixes ported from Playport's madeira-unix series)

- Source: github.com/playportdev/playport patches/madeira-unix 0001, 0007, 0113, 0122, 0124, 0133, 0145, 0221 (8 fixes)
  (GPL-3.0-or-later, same family as Madeira's licence; copied with credit to the Playport authors). Not BCD. Originals in source-playport/.
- Apply: `patch -p1` / `git apply` at the Madeira root (paths build/ntdll-unix, build/win32u-unix, build/wineserver). Checked in the cloud:
  `git apply --check` strict on the shared 0.2.180 files: OK. NOT compiled (no iOS SDK in the cloud), NOT device-tested.
- Differences from Playport's patches (our tree is far from their base, so loose context is not trusted):
  0001 hand-ported (our x18 patcher loop has no `skipped` counter; uses `continue` after writing a NOP).
  0103 (alignment fault to the SIGBUS path) was DROPPED by the clash check: our file already has the [unaligned-atomic] block (2026-09-19, hands the fault to FEX as
       80000002; MADEIRA_MACH_ALIGN_FAULT=0 turns it off) for exactly Playport's symptom. One approach per problem.
  0106 (NtReadVirtualMemory through Mach) was DROPPED by the clash check: our tree already fails a bad-source read through the [syscall-fault] __TRY path
       (isaac-guard-syscall) and partial-copy covers the server side; one approach per problem.
  0091 (stale JIT-pool copy) was dropped: loose apply landed in ios_pool_warmer_thread. Hand-port lead, see catalog.
  Added ONE off-switch scheme: `env.MADEIRA_PP_OFF = all` or comma list. Macro PP_FIX_ON(name) defined at the top of each of the 4 files
  (tested standalone with clang).
- Fixes (all from Playport's commit messages; their game evidence, NOT ours):
  | name | what | their evidence | off |
  | x18-xzr | MOV xzr,x18 became a store to sp=0 in the x18 patcher | clang emits it for a discarded TEB read | x18-xzr |
  | jit-exhaust | image mapping fails (STATUS_NO_MEMORY) when the JIT pool is exhausted instead of running into unowned memory | wedged launches | jit-exhaust |
  | atomic-wnr | LSE atomic permission faults are reported as writes using ESR WnR | i386 Wine Mono lock-prefixed patching got an access violation | atomic-wnr |
  | lrcpc2 | LDAPUR/STLUR emulated in the sub-floor window service (FEX with enablelrcpc2) | Football Manager 2022 looped on KUSER_SHARED_DATA read | lrcpc2 |
  | jit-alias-release | MEM_RELEASE retires the anonymous JIT aliases it frees (partial coverage keeps remainders as new entries) | later PAGE_READWRITE allocation read as zeros | jit-alias-release |
  | wr-strip-skip | a read SIGBUS skips the mach_vm_region call (61-75 us per split lock) | JWE protected code, 14,000 split locks/s | wr-strip-skip |
  | queue-mask | iOS never sets poll_events in set_queue_mask, so masks are stored and a sent message wakes a MsgWait thread | The Witcher 3 hung at quit (dinput worker) | queue-mask |
  | fd-flags | stdio fd import keeps existing status flags (O_APPEND) when adding O_NONBLOCK | app log O_APPEND cleared | fd-flags |
- Checked by reading: every identifier used exists in our files (ios_mono_alias_publish/retire, ios_pool_lock, IOS_JIT_MAX_ANON_ALIASES,
  get_fault_esr, mach_vm_read_overwrite, `done:` label and `ptr`/`status` in map_image_into_view, `is_write` in the bus_handler region query).
- NOT checked: compile; whether any fix changes a failing game of ours. Relevant by evidence only to: jit-exhaust (RE Requiem pool wall), queue-mask (hang at quit class), atomic-wnr/jit-alias-release (Mono games: Raft, Rain World, R.E.P.O.).
- Needs: laptop compile check, second review (Review: line), golden games + one Mono game.
- Left out on purpose (see catalog): 0091, 0019/0027, 0002, 0036, 0042, 0046, 0159 as hand-port leads.

## Added Nov 28 (fork read): va-ceiling
| fix | from | what |
|---|---|---|
| `va-ceiling` (virtual_ios.c get_host_addr_space_limit) | ShaoYuYo/playport madeira-unix 0111 | Use the kernel task ceiling (vmi.max_address) in both directions instead of only raising the hint-walk answer; the walk can overshoot and then each stack allocation scans an impossible band (786k failed Mach maps). Off: `env.MADEIRA_PP_OFF = va-ceiling`. Strict apply OK on 0.2.180. Not compiled. |
