# stuck-store-own-loop: review

## Self-review
- **What I read:**
  - in server_ios.c: ios_stuck_store_check (3936-4107), ios_thread_sampler_main (4109-4130), the probes arm block (7770-7800);
  - the batch 1 diag-quiet-defaults README, which explains why it left this file alone.
- **No double run.**
  - The new loop starts only when `probes < 2` (no sampler) or `ios_lean_diag` (the sampler skips the check at :4124).
  - In every other case the sampler runs it as before and no loop starts.
  - So at most one thread ever calls ios_stuck_store_check. That matters because it keeps unlocked static state (`ios_stuck[]`, `ios_stuck_logs`, `ios_stuck_fixed`).
- **No dependency on sampler setup.** ios_stuck_store_check uses only task_threads, thread_info/get_state, ios_ts_read (a vm_read_overwrite wrapper, :946-950) and ios_store_split_crossing. It needs nothing that ios_ts_calibrate sets up.
- **Runs once per task.** The arm block runs once task-wide (the `ios_ts_armed` CAS), so the loop starts at most once per task.
- **Same pattern as existing code.** The loop is dispatched to the utility QoS global queue and never returns, like the sampler, xprobe and wprof loops next to it.
- **`MADEIRA_STUCK_CHECK=0` is respected.** It is read inside the loop with the same parse as the sampler (:4113-4114), and the loop then returns at once.
- **Switch parse:** `MADEIRA_STUCK_OWN_LOOP` turns the loop off only for exactly "0"; every other value means the new default.
- **Applies cleanly: yes.**
  - `patch -p1 --dry-run`: pristine 0.2.180 succeeds with no offset.
  - The batch 1+2 tree (scratchpad/all2/build/ntdll-unix/server_ios.c) succeeds with hunk offsets +80 and +175, no fuzz.
- **Host check:** the full file cannot be parsed on Linux (Mach and dispatch headers). I extracted the new function and the new arm-block lines verbatim from the patched file into a stub file and ran `clang -fsyntax-only -fblocks -Wall` on it. The stub file has prototypes for wine_log_write, dispatch_async, dispatch_get_global_queue and ios_stuck_store_check, plus a static ios_lean_diag. Result: 0 errors, 0 warnings.
- **Not checked:** the rest of server_ios.c in context, an iOS build, or a device run.

## Laptop compile: pending

## Second review: pending
