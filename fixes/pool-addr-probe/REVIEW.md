# REVIEW pool-addr-probe
## Author self-check (R-J2 thread, Dec 2)
- Default OFF: nothing runs unless `pool-addr-probe` is 1 or 2. Off switch = remove the line. Compiled out of no path; adds ~110 lines of test code to JITAllocator.c (R-J5 already lists the allocator test code as cleanup).
- Never uses the real pool; own 1 MB regions; freed at the end (mode 2 skips freeing X if control/Y fail, fine for a test).
- Not shipped as a fix: log-only experiment (rule 15 spirit: diagnostic, default off). Delete after the answer.
- Risk: executing unprepared memory can kill the app; the probe catches SIGSEGV/SIGBUS/SIGILL, but a TXM kill (SIGKILL / debugger stop) cannot be caught. That is a test result, not a bug.
- NOT done: iOS build, Swift typecheck, device run. gcc -fsyntax-only of the probe block with stub types: OK. `patch -p1 --dry-run` on 0.2.181: clean. 183/184 source not in the shared folder: rebase check owed by the build thread.
- No second-review gate (rule 0f).
