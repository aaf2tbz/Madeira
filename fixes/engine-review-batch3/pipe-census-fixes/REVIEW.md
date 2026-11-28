# pipe-census-fixes: review

## Self-review
- I read completion.c (whole census, init, destroy, remove_completion), object.c (free_object, both create paths), thread.c add_queue / object_sync_add_queue, object.c get_obj_sync, ntdll sync.c NtRemoveIoCompletion (client wait), named_pipe.c:1444-1446 and fd_ios.c:1971-2010.
- E049: after the change, the add runs only on the `return true` path. A port whose init fails is never in the table. A port in the table still leaves it only through completion_destroy (completion.c:211-212, unchanged). If the table is full, add still returns silently, as before.
- E047: LIST_FOR_EACH_ENTRY over `c->wait_queue` walks the same links that `list_count` walked. Entries are `struct completion_wait` through `wait_queue_entry`, the same as add_completion at completion.c:326. This runs on the server thread, the only thread that changes these lists, so there is no race.
  - Limit: a thread blocked on the wait handle together with other handles (WaitForMultiple) also counts as blocked. That is still a real waiter.
- No log parsers in tools/, tests/, build/ or app/ match `attached-waiters`, `queued-with-waiters` or `pipe-census-1` (grep, *.py/*.sh/*.js/*.swift/*.m).
- Applies cleanly: **yes**. `patch -p1 --dry-run` on the pristine 0.2.180 file works with no offset. No batch 1 or 2 patch touches this file, so the same result holds on top of them.
- Host check: `clang -fsyntax-only -Wall` on the patched completion.c against the tree's wine/include and wine/server headers, with a stub config.h, with and without -DWINE_IOS. Result: 0 errors and 0 warnings, the same as the unpatched file.
  - A negative control (an undeclared symbol inserted into the new loop) did report an error, so the check really parses this code.
  - Not checked: an iOS cross build, or a link.

## Laptop compile: pending

## Second review: pending
