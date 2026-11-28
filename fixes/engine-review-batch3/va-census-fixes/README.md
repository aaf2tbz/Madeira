# va-census-fixes (engine review E019, E021, E022; markers ml-erE019, ml-erE021, ml-erE022)

Three diagnostic fixes in build/ntdll-unix/virtual_ios.c. Only E021's write order changes runtime behaviour, and it has an off switch.

## What
- **E019**: the `[va-own]` occupancy probe printed resident MB as `pages_resident * 4096`. iOS pages are 16 KB, so the figure was 4x too small. It now uses `<< 14`, like the other walks in the file.
- **E022**: the jumbo census meant to also record "base + 64 KB" for a guard-style reserve (whole MBs plus a 64 KB forbidden zone). Its test `(size & 0xffff) == 0x10000 - 0` can never be true. It is now `(size & 0xfffff) == 0x10000`, which matches the sizes seen in logs (0x400010000, 16 GB + 64 KB). The extra base only feeds the `[pool-owner]` search, a diagnostic.
- **E021**: an ml625 REPLACE in `ios_jit_anon_alias_add` reuses a slot that is still live.
  - It was counted as a reclaimed tombstone and as a new live slot, so `live=`/`tombstones=` in the `[jit-alias] ml630 census` and `anon alias table FULL` lines grew on every replace. Now a replace changes neither count. A reuse of a retired slot still counts one tombstone and one live slot, and an append counts one live slot.
  - The slot's end was also written before its key, so a lock-free `ios_jit_anon_alias_lookup` could match the old key with the new end and the new RW alias (a replace), or key 0 with the new end (a retired slot: any address below the end matches). Now a live slot's range is closed first (end = 0, barrier), the way the retire paths do it, and the end is written last, after the key.

## Why (pristine 0.2.180 build/ntdll-unix/virtual_ios.c)
- E019: 2707 `(unsigned)(((unsigned long long)info.pages_resident * 4096) >> 20)`. Compare 1503, 1517, 1569: `info.pages_resident << 14`.
- E022: 1965 `if (granted_n < 8 && (size & 0xffff) == 0x10000 - 0)`. Log sizes: grep of `[jumbo#N] ... size=` in /mnt/project-files/logs and games/*/logs found `size=0x400010000` (8 lines) and `size=0x1ffff0000` (10 lines). The new test is true for the first and false for the second.
- E021:
  - 5432-5446 is the ml625 REPLACE loop, which sets `idx` to a live slot (5438 "ml625 REPLACE overlapping entry").
  - 5464 writes `user_va_end` and 5472 writes `user_va` (the finding says 5463/5471; it is one line off).
  - 5474-5477: `if (idx == ios_jit_anon_alias_count) ... else ios_jit_anon_alias_tombstones++;` and `if (++ios_jit_anon_alias_live > ...)` run for a replace too.
  - Readers match on both fields: 5651-5662 `ios_jit_anon_alias_lookup` tests `fault_addr >= user_va && fault_addr < user_va_end`.
  - The retire order this copies: 5511 `user_va_end = 0;     /* readers match on user_va and the end: close the range first */`.

## Games
- E019: Cyberpunk 2077 and Subnautica 2 memory triage (a wrong number in logs).
- E022: Witcher 3 and Cyberpunk 64 GB reserve logs (`[pool-owner]` only).
- E021: Raft, other Mono/Unity and .NET games (census numbers). The write-order window is inferred, not seen in a log.

None of this is known to fix a crash.

## Off switch
```
env.MADEIRA_ALIAS_REPLACE_ORDER = 0
```
"0" restores the old field write order in `ios_jit_anon_alias_add` (read once, on the first add). The census counter fix (E021), the resident-MB figure (E019) and the jumbo test (E022) change only log numbers and the diagnostic owner search, so they have no switch.

ConfigCatalog: new key env.MADEIRA_ALIAS_REPLACE_ORDER (bool, default 1, JIT pool / anon RWX aliases).

## Online
Not needed (the review marked all three "not needed"; they are Madeira's own diagnostics).

## Credit
None.

## Test (iPad log)
- `[va-own] 0x... +N MB ... res=R MB`: R is now about 4x larger, and it should match the band census's resident figures.
- `[jit-alias] ml630 census live=L ... tombstones=T`: L no longer grows on `[jit-alias] ml625 REPLACE` lines. Over a Mono/Unity session it should stay close to the number of live code buffers.
- `[pool-owner] searching ... for N granted pool bases`: N can be one higher after a 16 GB + 64 KB reserve.

## Needs rebuild of
ntdll-unix.
