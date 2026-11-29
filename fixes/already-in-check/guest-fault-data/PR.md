# Guest access violations: name the memory the faulting access touched

Branch: `claude/guest-fault-data` (one commit, made on the Wave 13 tree test/wave15 bb9851f; commit in HEAD.txt)
Repo: insertfloppy fork, **draft** until Cameron has tested it on device. Diagnostics only: no behaviour change.

<!-- claude-projects-attribution: {"github_login":"ft7t8drgwf-wq"} -->
_Requested by **Cameron** · [project thread](https://claude.ai/code/project/chan_01RYsSHVyBApabNeqTgzQudY?thread=cmsg_01RYsSHVyBApabNeqTgzQudYWAW7YvTq6KGmAknYSFn3es)_

## Problem
A player's Brawlhalla (Steam 291550, Wave 13, iPhone14,7) closes before its window with 0xDEADC0DE. The report shows `AV WRITE of 705F950FC2` from FEX-compiled code (`stur x2,[x27,#2]` at pool pc 0x17d2f9658), after which the game's own crash handler ends it (Wine has no 0xDEADC0DE; steamerrorreporter64 starts twice).

The only memory line in the report is `[guest-rip]`, which queries the **PC**. For a FEX code buffer that always reads "NOT COMMITTED (jumped into nothing)", because Wine has no view of pool code carves. So the report points at the wrong address and says nothing about 0x705F950FC2, the one that faulted. The same misleading line appears in the Backrooms: Escape Together and 7 Days to Die launcher reports.

## Change
- `virtual_ios.c`: `ios_describe_fault_data()` reports for one address: the Wine view (base, size, vprot, committed or only reserved, guard, write watch), the host mapping (`mach_vm_region`, prot/max), whether it is in the JIT pool RX span, its RW alias or the FEX arena, and a verdict: nothing there (stale/wild pointer), reserved never committed (a commit failed or was skipped), read-only for Windows too (real guest fault), Wine-writable but host page not (Madeira bug), and so on.
- `signal_arm64_ios.c`: `ios_log_guest_exception` prints one `[guest-data]` line per distinct c0000005 (first 8 per session), verdict first because Get Help's report clips lines at 220 characters. The line contains `c0000005`, so Get Help's key-line filter keeps it.
- Signal-path safe: the host query takes no lock; the Wine view is read only if `virtual_mutex` (recursive) can be taken with trylock, otherwise it says "lock busy".

## Tests
- The new function compiled with clang/gcc `-Wall -Wextra` against stubs and printed the expected verdict for: no view + unmapped, reserved-only view, committed RW with a read-only host page, committed read-only view. All lines stay near 220 characters with the verdict inside the first 130.
- Not compiled for iOS (needs the PC toolchain). Not built, not device-tested.

## Device test
Any game that crashes with an access violation, e.g. Brawlhalla: the report should have a `[guest-data] c0000005 ... WRITE of 0x705f950fc2: <verdict>` line.

🤖 Generated with [Claude Code](https://claude.com/claude-code)

https://claude.ai/code/session_01QwPPpybM22E12zELFF5csH
