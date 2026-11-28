# getctx-suspend-window: review

## Self-review
- Read: mach_ios.c:492-510, 528-600, 747-782, 900-1193; madeira_cfg.h:140-160; wine/server/thread.c:970-1110.
- Same calls, same order: the new code calls ios_ctx_fp_enabled, ios_ctx_frame_enabled, then (only when `ios_pending_persistent_hold == thread`) ios_real_suspend_enabled and rs_flag_ok, as the old code did, only earlier. The `!thread->ios_mach_suspended` test stays after the capture, where it was. The server is single-threaded, so ios_pending_persistent_hold cannot change in between.
- One small difference: the old code called ios_ctx_frame_enabled only when have_native was set; now it is called every capture. It is cached for a second and has no other side effect than its first-call log line.
- Clash check: pending-prs folders with mach_ios.c hunks are getctx-guest, partial-copy and wine-11.22; all three are already in 0.2.180 (their mach_ios.c hunks reverse-apply on pristine). No batch 1-3 patch touches mach_ios.c (all3 has no copy).
- Applies cleanly: yes, `patch -p1 --dry-run` on pristine 0.2.180, no offset.
- Host check 1: the patched helper functions and the whole ios_fill_thread_context (and the unpatched one) were extracted with a stub header (host-stub.h: Mach types/calls and struct thread stubbed; struct context_data and SERVER_CTX_* copied from wine/include/wine/server_protocol.h). `clang -fsyntax-only -Wall -Wextra -Wno-unused-parameter`: 0 errors, 0 warnings for both.
- Host check 2: host-run.c runs the extracted function with stubs that count madeira_cfg_get, fprintf and ios_real_suspend_enabled calls made while the stub "thread" is suspended, with a fake syscall frame so the ml716 path runs. Old code: 5 such calls. New code: 0. With MADEIRA_GETCTX_SAFE_WINDOW=0: 5 (old order). Returned pc and the log text are the same in all runs.
- Not checked: an iOS build, a device run, whether the deadlock has ever happened.

## Laptop compile: pending

## Second review: pending
