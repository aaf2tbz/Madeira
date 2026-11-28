# slot-reuse review

## Self-review

- **Applies cleanly: yes.** I ran `patch -p1 --dry-run` on a fresh copy of the pristine 0.2.180 `server_ios.c`, `loader_ios.c` and `virtual_ios.c`. All three files checked with no fuzz or offset messages. The patch has 20 hunks.
- **Not compiled for iOS.** `clang -fsyntax-only` on the real files is not possible here, because they need the Wine headers.
- **Host harness.** The harness is `host-test/harness.c`; `host-test/RUN.txt` says how the inputs are cut. The changed functions are cut verbatim from the patched files and compiled as pure C with stubs. What it checks:
  - **fd cache, one process at a time:** 200 processes each register, add an fd, look it up and release. Then a late thread of the dead process must get the fallback, its add must be refused, its lookup must miss, and the released fd must be closed.
  - **fd cache, threaded:** 8 churner threads each run 20000 processes (3000 under TSan). Each one allocates or reuses a slot below the count, checks 20 times through the fast path that it gets its own cache (a stamp is written in the cache), then releases. Meanwhile 4 long-lived readers check that their cache never changes.
  - **The other tables:** hold-release register/drop/lookup, lowalloc alias and arena register/translate/retire, identity register/release on exit (a 32-bit entry is kept, a same-PEB re-register replaces the old entry), and a live keyed-event entry surviving 199 process exits.
- **Results:**
  - Default (and `MADEIRA_SLOT_REUSE=1` or `=yes`): all checks passed. The fd-cache high-water count was 1 for the one-at-a-time run and 11-12 out of 64 for the threaded run. No table refused an entry.
  - `MADEIRA_SLOT_REUSE=0` reproduces the old behaviour:
    - fd cache: 136 of 200 processes got the shared fallback, and 135 of them found another process's fd under their handle. This is the collision. The unmodified `assert( !cache.s.fd )` in `add_fd_to_cache` fires on it, so the harness turns that assert off and counts instead.
    - hold-release: 68 of 100 refused.
    - lowalloc: 152 of 200 refused.
    - identity: 37 children kept the session identity.
    - keyed event: the live entry was evicted.
  - The clang -O2, gcc ASan+UBSan and gcc TSan builds all report 0 check failures.
  - TSan reported 13 warnings. Every one is on `ios_fd_cache_count`: the fast path's `__sync_fetch_and_add( &ios_fd_cache_count, 0 )` against the plain `n = ios_fd_cache_count;` reads under the lock. Those three lines are unchanged from 0.2.180 (server_ios.c:5387, :5396, :5445), and the RMW adds 0. TSan reported nothing on `in_use`, `peb`, `cache`, the entry exchange or the other tables.
- **Not covered:**
  - The host is x86-64 (TSO), so weak ARM64 ordering is not exercised. The acquire/release pairing was checked by reading.
  - The real callers were not run: `process_exit_wrapper`, storm-end, `ios_jit_reclaim_process`, NtWaitForKeyedEvent, and the [zombie] late-thread timing.
  - The 16-release grace for the fd-cache memory is a count, not a time.
- **Known limits, unchanged by this patch:**
  - A process ended by TerminateProcess without the kill-reap patch (upstream-615 0006) never reaches either exit path, so its slots are still not freed.
  - The arena's bump pointer still only grows.
  - Inside one `add_fd_to_cache` call the macro re-reads the cache. If a process exits in the middle of that call, a late thread can still write one entry into the fallback. The window is a few instructions, which is far narrower than before.
- **BCD:** the keyed-event block was edited only around the existing structure (new release function, new branch before the round-robin). The README describes it without quoting it.
- **Markers:** every change has an `ml-er3` comment.

## Laptop compile: pending

## Second review: pending
