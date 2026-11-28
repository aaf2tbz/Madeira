# pipe-census-fixes (engine review 2026-11-28, E049 + E047, markers ml-erE049, ml-erE047)

Both changes are in the wineserver's completion-port census (wine/server/completion.c). The census only writes log lines (completion.c:167-169 "LOG ONLY ... Nothing here changes completion behaviour").

## What
1. **E049, use-after-free.** A completion port is now added to the census only after its sync object exists, i.e. once `completion_init` can no longer fail. Before this, a port whose init failed stayed in the census table after it was freed, and the next 10 s census pass read freed memory.
2. **E047, false "LOST-WAKE?" alarms.** The census now counts a waiter only when a thread is really blocked on that port right now. Before this, it counted every thread that had once called remove_completion on the port. A busy worker pool with a non-empty queue was then reported as a possible lost wake-up. The line now prints `blocked-waiters=` (threads waiting now) and `busy-attached=` (linked but not waiting). The summary line is renamed to `queued-with-blocked-waiters-10s+=` and tagged `rev=pipe-census-2`, so old and new logs cannot be mixed up.

## Why (evidence, 0.2.180 pristine)
**E049**
- completion.c:241 `ios_comp_census_add( completion );` runs before completion.c:243 `return !!(completion->sync = create_internal_sync( 1, 0 ));`.
- If init fails, the object is freed without ->destroy: object.c:532-535 (`if (!obj->ops->init || obj->ops->init( obj, params->init_data )) return obj;` ... `failed: free_object( obj );`) and object.c:583-586 (`unlink_named_object( obj ); free_object( obj );`). free_object (object.c:432-443) frees `obj->sd` and `obj`. It calls no destroy.
- The census slot is cleared only in completion_destroy (completion.c:211-212).
- The census reads `c->wait_queue` and `c->depth` of every slot (completion.c:186-192). It runs by default in desktop mode: fd_ios.c:2000-2006 (`pc_on = !(e && *e == '0')`), inside the MADEIRA_DESKTOP=1 10 s block (fd_ios.c:1971-1983).
- When can create_internal_sync fail? (event.c:346-350): the server-internal sync can fail on alloc_object, or the inproc one when its ioctl returns -1 (inproc_sync.c:102-107, `set_error( STATUS_TOO_MANY_OPENED_FILES ); ... return NULL;`). Both are rare (out of memory or too many open files).

**E047**
- completion.c:190 `waiters = list_count( &c->wait_queue );`.
- In DECL_HANDLER(remove_completion), completion.c:399-400 links the caller in (`current->completion_wait->completion = completion; list_add_head( &completion->wait_queue, ... )`) **before** the `if (!entry)` test at :401. A thread that got a message at once (the else branch, :406-418) stays linked while it works.
- A thread that is really waiting does so through `server_wait_for_object( wait_handle, ... )` (dlls/ntdll/unix/sync.c:4122). completion_wait has no get_sync (completion.c:87-97), so get_obj_sync returns the object itself (object.c:799-803) and add_queue puts the thread on `wait->obj.wait_queue` (thread.c:1244-1248, via object_sync_add_queue thread.c:1295-1303). So `!list_empty( &wait->obj.wait_queue )` means "a thread is blocked on it now".
- The pipe half of the census already counts only real waiters: named_pipe.c:1444-1446 `if (rd && !async_waiting( &end->read_q )) rd = 0;`.
- The false alarm shows up in a run the project calls good. logs-bnettest14/c55647ef-try9/madeira-log.txt:64854 has `[pipe-census] COMPLETION LOST-WAKE? port=0x12114f080 depth=2 attached-waiters=1 seen=2` (read). games/battlenet/trace-frozen-83733182.md:20 calls it a good run: "absent in good runs c55647ef and 6a0387dd" (read).

## Games
Overwatch 2 / Battle.net (the freeze hunt that read these lines), and any desktop-mode session (Steam, EA app).
- E049: a server crash under memory pressure is possible. It is *unproven*: no log shows it.
- E047: no player symptom. The fix stops false leads in log analysis. *Inferred* from the code path above and the one good-run log line.

## Off switch
No new switch. Both changes are log-only (no engine behaviour changes), and the E049 change only removes a dangling pointer. The existing switch still turns the whole census off:
```
env.MADEIRA_PIPE_CENSUS = 0
```
The old "attached" count is still in the log, as `blocked-waiters + busy-attached`, so nothing that the old line showed is lost.

## Online
- Upstream remove_completion has the same "link before the entry test" shape. See https://sources.debian.org/src/wine/10.0~repack-6/server/completion.c and https://goma.googlesource.com/wine/+/master/server/completion.c. Upstream has no census, so neither problem exists there.
- FEX-Emu, DXMT and WineHQ: nothing found for these Madeira-only census lines (GitHub and list.winehq.org searched; gitlab.freedesktop.org is blocked).

## Credit
None. All the code is Madeira's own.

## Test (iPad log, desktop mode, e.g. Battle.net)
- `[pipe-census] ---- completion ports=... queued-with-blocked-waiters-10s+=N ... rev=pipe-census-2` every 10 s.
- A busy launcher should show few or no `COMPLETION LOST-WAKE?` lines now.
- Any line that still appears has `blocked-waiters>=1`: a thread is really blocked on a port that has had queued completions for 10 s or more. That is worth a look.
- No `rev=pipe-census-1` lines (old build).

## Needs rebuild of
wineserver (wine/server/completion.c). Not ntdll-unix, FEX, DXMT, madeira-d3d12 or the app.

## Overlap with pending-prs
- pending-prs/pipe-census/pipe-census.patch created this code. It is already in 0.2.180 (in modified form, per part 6). This folder fixes it and does not duplicate it.
- No batch 1 or batch 2 patch touches wine/server/completion.c (their `+++` headers were checked). The patch applies on pristine and on the batch 1+2 tree.
