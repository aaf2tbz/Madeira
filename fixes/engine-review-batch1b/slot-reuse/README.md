# slot-reuse (engine review item 3, marker ml-er3)

Patch: `slot-reuse.patch` (`patch -p1` from the Madeira root, against 0.2.180). Files: `build/ntdll-unix/server_ios.c`, `build/ntdll-unix/loader_ios.c`, `build/ntdll-unix/virtual_ios.c`.

## What

Madeira has several fixed-size tables keyed by pseudo-process (PEB). When a process ended, its slot was marked free but was never used again, or it was never freed at all. So the tables filled up with the processes a session had ever *created*, not with the ones still *alive*. This patch makes all five tables give a freed slot to the next process:

1. **fd cache** (server_ios.c). A new process takes the first slot with `in_use == 0` before it takes a new slot at the count. The lock-free fast path still scans 0..count. A reused slot is written in this order: cache, then peb, then `in_use = 1`, each as a release store. The reader reads them with acquire loads and checks the peb again after it reads the cache. On release the slot's peb is set to `(void *)1`, which never matches a real PEB.
   - Release race (part10 finding 2). A late thread of a process that has exited (its PEB is in `ios_dead_pebs`) no longer takes a new slot. It gets the fallback.
   - `add_fd_to_cache` never stores into the fallback, so the fallback stays empty. That means "full" (64 *live* processes), a calloc failure and late threads all run uncached and share nothing. The old log text promised exactly this ("UNCACHED fds").
   - Release clears each entry with an atomic exchange before it closes the fd. So a late lookup misses the entry instead of getting a closed fd that may already be reused.
   - The cache memory is not freed straight away. It is parked in a ring of 16, and each cache is freed 16 releases later (sync.c does the same for the same reason).
2. **Process identity** (loader_ios.c). A 64-bit child's identity is now released when it exits.
   - This new `ios_proc_ident_release_exit` is called from a new `ios_exit_release_slots` in server_ios.c, right after `ios_fd_cache_release`. That happens in both `process_exit_wrapper` and the storm-end thread.
   - 32-bit (I386) entries are left for the guest-window teardown, as before.
   - Register now reuses an existing entry for the same PEB first, so a stale entry for a reused PEB can't shadow the new one.
3. **Keyed-event table** (loader_ios.c). This is a madeira-bcd block, so it is described here, not quoted.
   - A new `ios_default_keyed_event_release(peb)` empties a process's entries. It runs from the same exit hook. The handle is not closed, because it belongs to the dead process's handle table.
   - When there is no match, the store step now takes an empty entry first, then the entry of a dead PEB. Only after that does it fall back to the existing round-robin replacement.
4. **Hold-release table** (virtual_ios.c).
   - A new `ios_hold_release_lock` mutex is taken by register, lookup and a new `ios_hold_release_drop`.
   - `ios_jit_reclaim_process` calls the drop. The last entry moves into the hole.
   - The callback is still called outside the lock, as before (thread_ios.c:1247).
5. **lowalloc / low-alias table** (virtual_ios.c). A new `ios_lowalloc_take_slot` returns the first `!active` slot, else the next one. The arena's bump pointer still only grows. The arena is opt-in (MADEIRA_LOW_ALLOC=1, virtual_ios.c:34074) and keeps its own range limit.

## Why (0.2.180 lines, read)

- fd cache: server_ios.c:5403 `if (n < IOS_MAX_FD_CACHES)`, :5408-5412 (slot taken at `n`, count bumped), :5450 `ios_fd_caches[i].in_use = 0;` (nothing reuses it). The comment at :5426-5431 says the fallback "reintroduces cross-process handle collisions" and is "only reachable after 64 live pseudo-processes"; in fact it is reached after 64 *created*. Release race: :5455-5508 closes the fds, munmaps the blocks and `free( c );` while `#define fd_cache (ios_get_fd_cache()->blocks)` (:5513) re-reads the cache on every use. Compare the proc-socket table, already fixed the same way: :337-341 "Now the first free slot is taken".
- Identity: loader_ios.c:318 `#define IOS_MAX_PROC_IDENTS 64`. Register already prefers a released slot (:357-361), but `ios_proc_ident_release` (:388) is only called from the guest-window teardown (virtual_ios.c:16152-16154). `process_exit_wrapper` (server_ios.c:6466-6472) and storm-end (server_ios.c:446-447) release the fd cache but not the identity. When the table is full the log says "[proc-ident] registry FULL — %p keeps session identity" (loader_ios.c:366).
- Keyed event: loader_ios.c:3191-3204 (madeira-bcd). The table has 64 entries, replaces round-robin and has no release (part5-process-launch.md:80-84).
- Hold-release: virtual_ios.c:5051 `#define IOS_HOLD_RELEASE_MAX 32`. Register has no lock and appends (:5084-5099). :5091-5095 "TABLE FULL (%d) — peb=%p will leak holds". `ios_jit_reclaim_process` drops the alias callback (:14164) but not this one. The lookup runs on every thread exit that holds something (thread_ios.c:1229-1247).
- lowalloc: virtual_ios.c:34021 `#define IOS_LOWALLOC_MAX   48`, :34093-34096 and :34181-34183 `i = ios_lowalloc_count++;`. Retire only clears `active` (:34212, :34439).

## Games

These games are named as inferred cases; none is proven.
- tModLoader. Its launch runs a chain of short busybox64.exe processes (part5 finding 1, cited in part10-leftovers.md:15).
- Long Steam sessions (steamwebhelper) and Battle.net sessions. The part10 reader counted 26 and 21 fd-cache slots in one Battle.net/OW2 run each (logs/ow2-0.2.94-fresh-2026-11-22.txt, logs/ow2-0.2.95-tso-run2-2026-11-22.txt, per part10-leftovers.md:14; I did not re-read those logs). No log has been found with "SLOTS FULL" or "registry FULL", and part10-leftovers.md:131 says that grep timed out.

## Off switch

```
env.MADEIRA_SLOT_REUSE = 0
```

This is read once (`ios_slot_reuse_on`, server_ios.c). "0" restores the old behaviour in all five tables, including the shared fallback fd cache and the immediate free. "1" or anything else gives the new behaviour, which is the default. The only part the switch does not cover is the hold-release mutex, which is always on. It only adds locking and does not change any result.

ConfigCatalog note: this is a **new key**, `MADEIRA_SLOT_REUSE` (default 1, "0" = old behaviour). The build thread regenerates the catalog.

## Online

Nothing found that covers these Madeira-only tables. Upstream Wine has one fd cache per unix process (one process per address space), so it does not have this table. I ran one web search (Wine fd_cache, per-process, slot reuse): it returned only general wine-devel fd-cache threads, e.g. https://www.winehq.org/pipermail/wine-devel/2021-February/180635.html. I did not search FEX, DXMT or Mesa, because the code is Madeira's own ntdll glue.

## Credit

None. The idea is from the engine review findings (part10, part5, part2, part3b). No outside code and no BCD code is quoted.

## Test (iPad log)

- `[fd-cache] rev=ml571 new PEB-keyed cache slot=N peb=... (reused, ml-er3)`. With reuse on, N should stay at about the number of live processes, not climb with every helper.
- `[proc-ident] released peb=... (slot N)` now also appears for 64-bit children as they exit. `registry FULL` should not appear.
- `[hold-release] ml-er3 dropped peb=... (N live)` after a child exits. `TABLE FULL` should not appear.
- `[fd-cache] rev=ml961 released peb=...` still appears once per exit.
- With `MADEIRA_SLOT_REUSE = 0` the log shows `[slot-reuse] ml-er3 MADEIRA_SLOT_REUSE=0: ...` once.
- Good test runs: tModLoader start, and a long Steam or Battle.net session that starts and ends many helpers.
- A 32-bit child exit can now print `[proc-ident] release: peb=... was not registered` only if its entry was not I386. That should not happen and is worth reporting if it does.

## Needs rebuild of

ntdll-unix.

## Clashes with other pending-prs (checked by hunk ranges)

- Nothing else edits these functions.
- upstream-615-ubisoft-split 0002 adds a line near the top of `ios_jit_reclaim_process`, a few lines above this patch's `ios_hold_release_drop` line. The hunks are separate.
- upstream-615 0006 (kill-reap) ends a killed process through `ios_end_child_process_async`, which is the storm-end path. So it also gets the new release.
- ios26-init-fault and wine-11.22 have hunks in server_ios.c around 5522-5706 in older numbering, in different functions (config dir, fd receive).
