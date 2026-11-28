# stale-image-give-back (engine review E029, marker ml-erE029)

## What
When a game image is unloaded between the moment mprotect_exec takes a JIT pool range for it and the moment it copies the image, the load fails (as before) but the range it just took is now given back to the pool freelist instead of staying allocated until the process exits.

## Why
- Pristine 0.2.180 build/ntdll-unix/virtual_ios.c:21506-21515, the second `[stale-image]` probe. Its own comment (:21507-21508): "The range just taken stays allocated (there is no release for a range that is not registered yet)". The path then does `mprotect( base, size, PROT_READ ); errno = ENOMEM; return -1;`.
- The range comes from ios_pool_alloc_range_tagged / ios_pool_low_image_range just above (:21460-21476), both of which record a ledger entry `{off, alloc_size, peb}` (ledger write in ios_pool_alloc_range_ex, all3 virtual_ios.c:3551-3555; low image: all3 :3783-3786). `offset` was then shifted by `data_delta` (:21478-21482), so the ledger offset is `offset - data_delta`.
- Batch 1 rwx-fail-honest (ml-er8) adds `ios_pool_unalloc_range( off, size )` (all3 virtual_ios.c:3902-3928): it removes the current process's ledger entry and puts the range on the freelist with the reuse grace, or keeps it (big-image slot / freelist full) until exit as before. This patch calls it.
- An in-place reload (`reload_jit` set, :21450-21460) is skipped: that range is the process's existing copy and stays in its ledger by design.

## Games
Resident Evil (Requiem runs with a shrunk pool) and Steam (Dock) launch flows that load and unload DLLs. Inferred: the links in findings.json say the leak itself is not logged; no log line ties a game failure to this path (unproven).

## Off switch
```
env.MADEIRA_STALE_IMAGE_GIVE_BACK = 0
```
Read once. Default (unset or anything but "0"): give the range back. "0": keep it allocated until the process exits (old behaviour); one dprintf line says so.

ConfigCatalog note: new key MADEIRA_STALE_IMAGE_GIVE_BACK (default 1), for the build thread's catalog regen.

## Dependency
Needs batch 1 **rwx-fail-honest** (defines ios_pool_unalloc_range). The patch applies on pristine 0.2.180 too, but compiles only with rwx-fail-honest applied first.

## Online
Nothing found for this bug (finding onote: terms "FEX image unload leak, pool range release"; Madeira-local).

## Test (iPad log)
After a `[stale-image] #n mprotect_exec (before the copy): ...` line, the next line should be `[jit-pool] ml-er8 off=0x... size=0x... given back to the freelist` (or "kept until the process exits" when the range is in the big-image slot). With the switch at 0, a `[stale-image] ml-erE029 MADEIRA_STALE_IMAGE_GIVE_BACK=0 ...` line appears once.

## Needs rebuild of
ntdll-unix
