# wow64-hot-smc-check: review

## Self-review
- Base: the scratch 0.2.180 source `src/Madeira/FEX` (base plus fex-patches 0001-0027 per part1-fex.md:5).
- Applies cleanly: yes. `patch -p1 --dry-run` from a Madeira-root copy of the pristine `FEX/Source/Windows/WOW64/Module.cpp` gives no offset. It also applies to the scratch `fexship` tree, which already has fex-wow-rax-zext and playport applied: offsets 3/10/15, no fuzz.
- Overlap with pending-prs that touch WOW64/Module.cpp:
  - fex-wow-rax-zext: 355, 983 and 1427/1448 (after `Context::HandlerConfig.emplace`).
  - fex-skip-reserve-track: 355, 1442 and 2163.
  - My hunks are at 937 (before `class WowSyscallHandler`), 1052 (after InvalidateGuestCodeRange) and 1463 (after the [smc-hot] log). The nearest is the 1442-1453 context of skip-reserve-track and rax-zext against my 1460-1468, and they do not overlap. I put the static before the class on purpose, because both of those PRs add their statics right after the `InvalidationTracker;` line at 357.
  - l1-null-guard, halo-mcc-exit-ring, sigbus-diag, fh6-smc-block and fex-playport-split-mono do not touch WOW64/Module.cpp.
  - section-views adds the shared-view branch to the ARM64EC override only.
- Checked by reading:
  - The SyscallHandler virtual signature (SyscallHandler.h:43).
  - IsHotSMCPage is lock-free (atomics only, InvalidationTracker.cpp:862-874), so it is safe from CompileBlock.
  - InvalidationTracker is emplaced before the switch is read and before any compile (Module.cpp:1452).
  - WOW64/Module.cpp includes no `<cstring>`, so the switch is parsed with character compares, not strcmp.
- Host check: clang++ 18 and g++ `-std=c++20 -fsyntax-only` passed on the new static, the override inside a stub class derived from a stub `FEXCore::HLE::SyscallHandler` with the same virtual, and the patched init block. All three were extracted verbatim from the patched file (scratchpad/hostcheck/wow_stub.cpp). It was not compiled for iOS or the WOW64 mingw target, and nothing was run.

Laptop compile: pending

Second review: pending
