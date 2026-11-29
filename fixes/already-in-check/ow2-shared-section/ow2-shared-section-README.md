# ow2-shared-section (build thread, Nov 17 2026). For the next Battle.net test build only, not 0.2.29.

Branch queue/ow2-shared-section (ea90e249 + ffc3af24) on test/bnet17 8719d7a3 (wine pin f55cdef7). Patch: ow2-shared-section.patch (2 commits). Host check: check-ow2-shared-section.py.

## What it does
No new code. Battle.net's recommended list goes to version 6 and turns on an existing opt-in switch:
`env.MADEIRA_SHARED_SECTION_EXEC = 1`.

Overwatch 2 is started by Battle.net in the same session, so the switch reaches it. In bnettest17 (log d6474f0f), Overwatch_loader.dll maps one 1 MB section twice: view A 0x7081450000 EXECUTE_READ, then view B 0x7081550000. When A is mapped, mprotect_exec takes the anon-RWX alias path, logs "[jit-copy] ml634 PRE-REMAP ... copied into pool", and replaces A with a JIT-pool copy (all zeros at that moment). The loader writes its code through B and jumps into A, which is still zero. The log then shows "[smc-gen] ... NEVER WRITTEN AT ALL", then c0000005 and "Overwatch_loader.dll failed to initialize".

With the switch, ios_guest_section_is_host_data() (virtual_ios.c, contributed upstream as #516) runs in mprotect_exec BEFORE the ml634 path. For a pagefile-backed (SEC_COMMIT/SEC_RESERVE) view, it drops only the host exec bit, so the view keeps its shared backing and no pool copy is made. It skips images, file-backed sections, VPROT_ARM64EC, system views, native EC code and views in a 32-bit window. The log line is "[guest-section] <addr>+<size>: preserving shared backing for translated code". Wine keeps VPROT_EXEC for the guest.

FEX still has to know the range is code. The source's own comment says that needs the companion ntdll-xsec.dll, which this tree doesn't build. But the wine pin's map-exec-view (c856b2aa, signal_arm64ec.c notify_map_view_of_section) already sends pNotifyMemoryProtect for an executable view with no ArbitraryUserPointer. d6474f0f shows "[map-exec-view] #1" for view A, so FEX is told.

## Off switch
`env.MADEIRA_SHARED_SECTION_EXEC = 0` in Battle.net's own config (or Reset to Recommended after removing the line) gives the old pool-copy behaviour.

## Not proven / for the reviewer
- UNPROVEN that the section is pagefile-backed (SEC_COMMIT). No NtCreateSection line in the log. If it is file-backed, the switch doesn't apply and nothing changes. Look for "[guest-section]" lines in the next log.
- UNPROVEN that view B is the same section (it follows A directly and has the same size).
- The switch is session-wide in a Battle.net session: Battle.net.exe, Agent.exe and any game started from it. Any executable pagefile-section view in an x64 process keeps its backing. Chromium/V8 code comes from VirtualAlloc, not sections, so it isn't affected (not checked in a log).
- Anti-cheat: this is Windows behaviour (two views of one section share pages), not a bypass.
- Overwatch 2 may still stop later for other reasons (anti-cheat).

## Checked on the PC
check-ow2-shared-section.py passes: switch opt-in, the section test sits before ml634, only the exec bit is dropped, map-exec-view is in the branch's wine pin, and only Battle.net's list sets it. check-game-recommendations --require-swift and check-battle-net pass. check-config-catalog fails on test/bnet17 with or without this change, so that failure was already there.
