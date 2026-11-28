# iat-sync-snapshot (engine review E034, marker ml-erE034)

## What
When a program changes the protection of part of a pool-copied image, NtProtectVirtualMemory copies that region into the image's JIT-pool copy. It then re-applies DIR64 relocations and translates pointers. This "IAT sync" runs after virtual_mutex is released. It used to read the image's mapping-table slot (`ios_jit_mappings[idx]`) again at each step. If another thread tombstoned that slot and gave it to a new image in the middle of the sync, the later steps read the NEW image's jit_base and reloc table and wrote DIR64 fixups into that other image's live pool copy.

Now the sync:
- reads the slot's fields once, at the start;
- checks that the slot still holds the same pe_base, jit_base and size before it starts, before the DIR64 re-apply, and before the pointer translation;
- when the slot changed, logs one line and drops the rest of that sync, because the image it was for is gone.

## Why (file:line refer to pristine 0.2.180 build/ntdll-unix/virtual_ios.c)
- 38973 `server_leave_uninterrupted_section( &virtual_mutex, &sigset );`. The sync comes after it, at 39066-39470 (39073 `ERR("iOS NtProtect-sync: triggered, scanning %d JIT mappings\n", ...)`).
- Re-reads during the sync: 39109 (`ios_jit_mappings[idx].jit_base`), 39155-39163 (reloc_rva/reloc_size for the keep bitmap), 39215-39216 (text_offset/text_size), 39250-39261 (the DIR64 block re-reads jit_base, reloc_*, pe_image_base and size, then writes `*fixup += r_delta`).
- The slot can change without virtual_mutex. `ios_jit_reclaim_process` (14148) takes only `ios_pool_lock` (14173) and tombstones slots (14190-14194: `size = 0`, barrier, `pe_base = NULL`). Its comment at 14138-14140 says it runs on the dying process's thread. `ios_jit_add_mapping` reuses a tombstoned slot right away (4707-4752: "prefer a tombstoned slot"). The overlap purge at 4694-4705 ("STALE image mapping purged on add", 4696) also tombstones.
- So taking the snapshot under virtual_mutex, as the finding suggests, would not help: the writers do not hold it. The snapshot plus re-checks follow the writer order the lock-free readers already rely on (fields first, barrier, then pe_base).
- What a dropped sync leaves behind: copies already made went to the OLD pool range. Reclaim leaves freed ranges intact for the reuse grace (`IOS_POOL_REUSE_GRACE_SEC 3`, 596; best-fit skips ranges inside the grace, 3023). The purge paths do not free pool bytes at all (comment 15399-15400).
- The source admits the unlocked context at 39143-39146: "this runs after virtual_mutex is released: two syncs at once would mix their bits".

What this does not close: a sync that stalls for more than the 3 s grace, so that its old range is handed to someone else. A full fix would need the sync to hold ios_pool_lock, and it calls code (memcpy from guest pages that can fault, the translate helpers) that I did not prove lock-safe.

## Games
Possibly multi-threaded loaders and process churn: Battle.net/Overwatch 2, Steam/CEF. Unproven: the race is inferred and no log shows it.

## Off switch
```
env.MADEIRA_IAT_SYNC_SLOT_CHECK = 0
```
"0" turns the three slot checks off (read once). Exact effect: the sync then never drops. The only difference from the old code is that the fields are read once at the start instead of again at each step, and that matters only while a slot is changing.

ConfigCatalog: new key env.MADEIRA_IAT_SYNC_SLOT_CHECK (bool, default 1, category JIT pool / memory). The build thread regenerates the catalog.

## Online
Nothing found. Search: "wine NtProtectVirtualMemory virtual_mutex race JIT mapping table slot reuse". The IAT sync is Madeira's own code; upstream Wine has no pool copies.

## Credit
None.

## Test (iPad log)
- `[iat-sync] ml-erE034 slot N (image ... jit ...) changed <stage> of <region>: rest of the sync dropped`. This shows only when the race really happened. At most 16 lines.
- Normal runs: the `iOS JIT IAT sync:` and `[iat-sync] region ... translated N pointers` lines are unchanged.

## Needs rebuild of
ntdll-unix.
