# Self-review
- Read CallRetStack.h:60-95 and :210-245 (pristine 0.2.180). The change is inside `#ifdef FEX_IOS_HOST`, where `std::once_flag` / `std::atomic` are already used (:62-64, :88), so no new include.
- Not touched by any of the 53 earlier patches (all3/ has no CallRetStack.h) or by any pending-prs patch I grepped (`zero-by-decommit`, `CallRetStack.h`: hits in fex-flush-own-lock 0001 and upstream-615-ubisoft-split 0019 are on other files' lines, no hunk on this file).
- Applies cleanly: `patch -p1 --dry-run` on a pristine copy, no offset. all3 does not contain the file, so on top of the 53 it is the same pristine file.
- Host check: the new block was extracted into a stub TU (LogMan::Msg::EFmt and InternalThreadState stubbed) and built with `clang++ -std=c++20 -Wall -Wextra`: no warnings. Ran it: 3 calls print once with the switch unset, 3 times with `MADEIRA_FEX_CALLRET_LOG_ONCE=0`. The real file was NOT compiled (no ARM64EC/mingw toolchain here); the fmt format string has 3 `{}` for 3 arguments, checked by eye.
- Behaviour: log only. The decommit still runs on every thread.

Laptop compile: pending
Second review: pending
