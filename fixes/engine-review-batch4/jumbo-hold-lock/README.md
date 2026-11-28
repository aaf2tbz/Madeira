# jumbo-hold-lock (engine review E242, marker ml-erE242)

## What
The jumbo holdback's two release functions, ios_jumbo_holdback_take and ios_jumbo_holdback_carve, now run their check-munmap-update under a small mutex, so two threads cannot both release the same held range.

## Why
- Pristine 0.2.180 build/ntdll-unix/virtual_ios.c:2605-2619 (take): reads ios_jumbo_hold_base/size, tests the size, munmaps the whole hold, then zeroes both. :2640-2662 (carve): tests, munmaps the top slice, then `ios_jumbo_hold_size -= size;`. No lock.
- Callers: NtAllocateVirtualMemory's jumbo paths (pristine :35726 and :36112) and anon_mmap_alloc's ml1029 carve (:9765). The ml1194 comment (:10387-10391) says "not every caller of that holds virtual_mutex (anon_mmap_alloc's ml1029 carve, ios_jumbo_holdback_init, ...)".
- Two threads can both pass the size test; the second munmap then removes whatever the first thread mapped at the hold in between (host test reproduces the double hand-out with a slow munmap stub: 50 of 50 rounds).
- The lock is a leaf: munmap, dprintf and the atomic ios_va_release_note are the only calls under it; virtual_mutex is never taken under it.

## Games
GTA V / RDR2: the RDR2 lists set `env.MADEIRA_RDR2_VA_HOLD = 1` (GameRecommendations.swift:196, :266), which fills the same holdback (pristine virtual_ios.c:19057-19060: hold_size and hold_min = IOS_SC2_RDR2_HOLD_SIZE); RDR2's hold only serves the 8960 MB reserve (hold_min) and keep = 0, so carve never runs there and the race needs two concurrent 8960 MB reserves (unlikely). `jumbo-mb` / `jumbo-keep-mb` users (Witcher 3 / Cyberpunk large reserves per the finding) can race take against carve. Inferred, no log shows it.

## Off switch
None: it adds locking only and changes no result (same precedent as slot-reuse's hold-release mutex).

## Online
Nothing Madeira-specific found. General background on MAP_FIXED/munmap clobbering another thread's mapping: https://lore.kernel.org/linux-man/CAG48ez1bV_zZP3Y2ioDndP+H8mLCcxOtU1vCbWe7Q8myEGfXQQ@mail.gmail.com/

## Also changes
tests/host/check-rdr2-va-hold.py: its C fixture extracts the code from ios_jumbo_hold_base through take, which now contains the mutex, so the fixture includes <pthread.h> (one line). Without it that script fails to build (seen in this check).

## Test (iPad log)
Nothing new logged. `[jumbo-hold] ml996 releasing the holdback ...` must appear at most once per hold, and never followed by a second "releasing" for the same base.

## Needs rebuild of
ntdll-unix
