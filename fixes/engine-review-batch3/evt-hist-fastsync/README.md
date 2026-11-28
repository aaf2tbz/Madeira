# evt-hist-fastsync (engine review 2026-11-28, E046, marker ml-erE046)

## What
The `[evt-life]` event-history dump (wine/server/event.c, printed by `[srv-stuck]`) no longer says "NEVER SET BY ANYONE" about an event that a client may have set without telling the server. The dump changes in four ways:
1. **The client "wake" request is counted.** The server now records MADEIRA_EVENT_OP_WAKE, the request a fastsync client sends when it set the event in the shared cell and a server waiter is queued. It appears as the new op `client-SET-wake` and as `wake=N` on the `[evt-life]` counters line.
2. **The verdict depends on who can set the object.** The old text stays only for an event whose sync is a plain server sync with no fastsync cell; only the server can set that one. Two other cases now print `<-- no SERVER-side set recorded; a client can set this object without the server, and such sets are NOT counted`:
   - an event with a fastsync cell;
   - a madsync (inproc) event.
3. **A new line shows the cell's state.** For a fastsync event, one extra line shows its state now: `[evt-life]   fastsync cell=N gen=G state=S signaled-now=0/1 srv_waiters=W`.
4. **The global ring names all ops.** It now prints names for wait-begin and wait-end, which were "?" before (`r->op < 6`), and for the new op.

## Why (evidence, 0.2.180 pristine)
- **The verdict text:** event.c:795 `st->n_set ? "" : "   <-- NEVER SET BY ANYONE, for the whole life of this object"`.
- **Only server-side set_event is counted:** event.c:827-831 (`ios_evt_record( event, event->sync, IOS_EVT_SET, -1 ); signal_sync( event->sync );`). The WAKE request at event.c:1081-1085 calls only `madeira_event_sync_wake_queue( event->sync );`.
- **The client NtSetEvent can skip the server:**
  - dlls/ntdll/unix/sync.c:2236-2245: `case MADEIRA_FAST_DONE: return STATUS_SUCCESS;`, and `op = MADEIRA_EVENT_OP_WAKE;` for MADEIRA_FAST_SERVER.
  - sync.c:2251 `inproc_set_event( handle, prev_state )` (madsync) returns before any server request.
  - The header says the same: include/wine/madeira_fastsync.h:81 `client:  store state = SET (seq_cst); load srv_waiters (seq_cst)`.
- **Fastsync is the default:**
  - event.c:73-77 accepts "auto".
  - The finding cites ConfigCatalog.generated.swift:836 and WineProcessBridge.m:2585-2586 `setenv("MADEIRA_FASTSYNC", "auto", 0)`; I did not re-open these two.
  - The client arms the wake path once traffic passes a threshold (madeira_fast_auto_check, sync.c:1275-1293, which prints `[fastsync] wake path armed ...`). It never disarms.
- **The server cannot see "armed"** (it is client-side state, sync.c:1289 `__atomic_exchange_n( &madeira_fast_on, 1, ... )` in the client process). So the dump keys on the fact it can check: whether this object has a cell (or is inproc).
- **The log:**
  - games/battlenet/logs-bnettest22/6c7fc237/6c7fc237-bnettest22-madeira-log.txt has `[fastsync] mode=auto` at line 503 and 67 "NEVER SET BY ANYONE" lines (both checked with grep).
  - It has 0 "wake path armed" lines, so in that run the 67 verdicts were probably true.
  - The wording becomes wrong only in runs where the wake path arms. After this patch, in a run like that one the 67 lines would read "no SERVER-side set recorded" instead, and the cell line shows the state.
- **The other verdict is not affected.** event.c:819 ("The ring never wrapped, so this event genuinely was never set ...") prints only when the global ring holds no op for the object (`if (!n)`, :811). event_init records a create for every event (event.c:869), so for an event it prints only after the ring wrapped. In that case the "WRAPPED ... UNSAFE" text is chosen instead. So the :819 text is unchanged.

## Games
Overwatch 2 / Battle.net freeze hunt, and any `[srv-stuck]` analysis (ml805 comment, event.c:650-657, a RenderThread deadlock case). There is no player symptom: this is log text only. *Inferred:* no log with an armed wake path was examined.

## Off switch
None: log text only, no engine behaviour change. The extra record on the WAKE request writes only to the existing history rings (ios_evt_record, event.c:744-755), as every server set already does.

## Online
Nothing found. This is a Madeira-only diagnostic: GitHub (FEX-Emu, DXMT, gamesir-labs/dxmt) and list.winehq.org were searched. gitlab.freedesktop.org is blocked.

## Credit
None.

## Test (iPad log)
- In a run with `[fastsync] wake path armed`, any `[srv-stuck]` dump of an event shows:
  - `wake=N` on the `[evt-life]` line;
  - a `[evt-life]   fastsync cell=...` line;
  - no "NEVER SET BY ANYONE" for cell events.
- In a run with `MADEIRA_FASTSYNC=0`, "NEVER SET BY ANYONE" can still appear, and there it is true.
- In `[evt-hist]` lines, `wait-begin` / `wait-end` / `client-SET-wake` appear in place of `?`.

## Needs rebuild of
wineserver (wine/server/event.c). Not ntdll-unix, FEX, DXMT, madeira-d3d12 or the app.

## Overlap with pending-prs
- No folder in pending-prs, batch 1 or batch 2 has a `+++` header for wine/server/event.c (grep over pending-prs/*/*.patch and out2/*/*.patch).
- The patch applies on pristine and is unaffected by batches 1 and 2.
