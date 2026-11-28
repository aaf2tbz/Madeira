# pool-full-keep (engine review E020, marker ml-erE020)

## What
The JIT pool keeps two fixed tables: a ledger of live pool ranges and a freelist of freed ranges. Each one held 1024 entries. When a table was full, the range was lost for the rest of the session. A range that never gets a ledger entry is never reclaimed. A freed range that gets no freelist slot is never handed out again. This patch:
- raises both tables to 4096 entries;
- logs every range that a FULL path still loses, with a running "lost this session" byte count. Two of those paths used to drop ranges without any log line;
- makes the RECLAIM line count only the bytes that actually went on the freelist. It used to count the whole range.

## Why (file:line refer to pristine 0.2.180 build/ntdll-unix/virtual_ios.c)
- 584 `#define IOS_POOL_LEDGER_MAX 1024`, 595 `#define IOS_POOL_FREE_MAX 1024`.
- Ledger full, 3483: `"[jit-pool] ledger FULL — range off=0x%lx will never be reclaimed"`.
- Freelist full while a dead process is reclaimed, 14333-14337: `ios_pool_free_put(...)` returns 0, then `"freelist FULL — leaking range"`. 2890-2917: free_put already merges adjacent entries before it gives up, so a full list means the range is not adjacent to any entry.
- Silent drops: 3296 `for (r = 0; r < nr && ios_pool_free_count < IOS_POOL_FREE_MAX; r++)` (poisoned runs; the runs after the cap are dropped without a log line); 3400 `if (ios_pool_free_count >= IOS_POOL_FREE_MAX) continue;` (split-pool pieces below the hole).
- Over-report, 14338: `if (put) { total += size; ranges++; }` adds the whole range even when only some runs were put.
- How close real sessions get: logs/gtav-epic-desktop-0.2.101-2026-11-26.txt:90912 `[jit-pool] reused freed range ... (freelist 704 ranges)` after 36 `RECLAIM peb` lines in that log. That is 69% of the 1024 cap in one session. The comment at virtual_ios.c:152-153 records StarCraft via Battle.net at "near 700 live images", and each image copy is one ledger entry (3475-3481).
- A bounded grep of logs/ for "freelist FULL" and "ledger FULL" found no hit. No recorded log shows the leak itself. The cap is close enough that a longer session can reach it.

Not changed, on purpose:
- The finding's "retry the CAS" at 565 (`else __sync_bool_compare_and_swap( reserved, mine, mine - added );`). The comment at 557-561 says that giving the bytes back after a later carve sits on top "could overlap one placed below the hole", so the waste is the safe choice. A retry loop would give them back, which that comment rules out.
- The tagged-whole path at 14304-14317. When the list is full it falls through to the free_put path (the count check is part of its `if`), so it does not drop anything by itself.

## Games
Long sessions with many process restarts: Battle.net/Overwatch 2, GTA V/RDR2 (Rockstar and Social Club helpers), Steam with CEF helpers. Inferred: no log shows a FULL line. The GTA V Epic log above is the closest measured case.

## Off switch
```
env.MADEIRA_POOL_FULL_KEEP = 0
```
"0" brings back the old cap of 1024 for both tables. Any other value, or no value, keeps 4096. The value is read once (`ios_pool_table_cap()`). The lost-bytes log lines and the RECLAIM count fix only change log output and are not behind the switch.

ConfigCatalog: new key env.MADEIRA_POOL_FULL_KEEP (bool, default 1, category JIT pool). The build thread regenerates the catalog.

## Cost
The static tables grow from 32 KB to 128 KB (ledger, 32-byte entries) and from 40 KB to 160 KB (freelist, 40-byte entries), in BSS. The scans (best-fit, live-overlap) loop over the live count, not the cap, so they cost more only when the tables really hold more entries.

## Online
Nothing found. Searches: "FEX-Emu JIT code pool freelist full leak allocator fragmentation" and "wine NtProtectVirtualMemory virtual_mutex race JIT mapping table". This allocator is Madeira's own.

## Credit
None. No outside code.

## Test (iPad log)
- A long Battle.net, Rockstar or Steam session: no `ledger FULL` or `freelist FULL` lines. If one does show, it now has `(0x... lost this session)`.
- `[jit-pool] ... (freelist N ranges)` can go above 1024 without any FULL line.
- With `env.MADEIRA_POOL_FULL_KEEP = 0`, FULL lines print the cap as `(1024)`.

## Needs rebuild of
ntdll-unix. The patch also changes two host-test fixtures, tests/host/check-pool-placement.py and check-pool-low-images.py. Each gains one line, `static size_t ios_pool_full_lost;`, because they compile ios_pool_alloc_range_ex from the source.
