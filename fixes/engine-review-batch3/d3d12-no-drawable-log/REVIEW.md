# REVIEW: d3d12-no-drawable-log

## Self-review
- Change: one hunk in mad_present_run (madeira_d3d12.c:22230-22235). `static unsigned said; said++ < 3` becomes an InterlockedIncrement counter (LONG), logged when n <= 3 or n % 300 == 0. The InterlockedIncrement is there because mad_present_run runs on the queue worker or on the caller (ml1121 comment at :22102). The marker is ml-erE067.
- s->presents is UINT64 (struct mad_swapchain, :21694-21716), printed with %llu and a cast, as the file's other lines do (:22284).
- No behaviour change: the same return, and mad_swd_step(s->queue, 0) is still called.
- Overlap: no batch 1, batch 2 or other pending-prs patch touches these lines. diff pristine vs scratchpad/all2 shows no change in the :21694-22800 range. It does not overlap d3d12-resize-buffers either.
- Applies cleanly: yes. Pristine: no offset. all2 (batch 1 + 2): offset 107. On top of d3d12-resize-buffers: offset 2/109.
- Host check: there is no mingw or d3d12 headers here, so the file was NOT compiled. I checked the logic of the counter by reading it. The format string matches its arguments: %ld (long) and %llu (unsigned long long).
- Not checked: a real PE build, and behaviour on a device.
- E067's SyncInterval and waitable parts: not fixed. The README gives the reasons (iOS ignores displaySyncEnabled, winemetal_unix.c:4624-4626 and 4670).

## Laptop compile: pending

## Second review: pending
