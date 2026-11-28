# evt-hist-fastsync: review

## Self-review
- **What I read:**
  - event.c: the fastsync cell code, event_sync and its ops, ml805/ml807 history, ios_evt_dump_for, set_event/reset_event, event_init, DECL_HANDLER(event_op);
  - madeira_fastsync.h (the sg packing macros, srv_waiters);
  - ntdll sync.c NtSetEvent and the auto-arm code.
- **The new code reads only existing state.** It reads `event->sync`, `event_sync.cell` (iOS only, under `#ifdef WINE_IOS`), the cell's `sg` and `srv_waiters` with seq_cst atomic loads (the same loads event_sync_state uses, event.c:257-266), and `event_sync_state()`. No write to any sync state was added.
- **The struct and op changes are safe:**
  - `n_wake` is added to `struct ios_evt_stats`, which event_init clears with memset (event.c:863).
  - The new enum value is appended last, so the existing op numbers are unchanged.
  - The name bounds now use the array size, so no index can run past the table.
- **Extra cost:** one ios_evt_record per WAKE request, which is a server round trip anyway.
- **Not done:** a client fast set that needs no server waiter (MADEIRA_FAST_DONE) is still not counted. It cannot be: the server never hears of it. The text says so.
- **Applies cleanly: yes.** `patch -p1 --dry-run` on pristine 0.2.180 succeeds with no offset. No batch 1 or 2 patch touches event.c.
- **Host check:**
  - `clang -fsyntax-only -Wall` on the patched event.c, with the tree's wine/include and wine/server headers and a stub config.h, with and without -DWINE_IOS. Result: 0 errors, 0 warnings, the same as the unpatched file.
  - The non-iOS run checks that the `#ifdef WINE_IOS` guards are complete: ios_evt_dump_for itself is not under WINE_IOS.
  - Not checked: an iOS cross build, a link, or a run.

## Laptop compile: pending

## Second review: pending
