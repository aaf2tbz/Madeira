# detach-probe-fls-bound (engine review E309 part 3, marker ml-erE309)

Patch: `detach-probe-fls-bound.patch`, against pristine 0.2.180. Apply with `patch -p1` from the Madeira root. File: `wine/dlls/ntdll/loader.c` (LdrShutdownThread [detach-probe]).

## What
The ml843 [detach-probe] runs for the first 12 thread exits of every x64 process. It treats `NtCurrentTeb()->FlsSlots` as an array of 128 pointers. In this tree that field is a `TEB_FLS_DATA` of 80 bytes (a LIST_ENTRY and 8 chunk pointers), so the loop reads about 940 bytes past that heap block and can never find an FLS value. With this patch the probe walks the FLS data chunks the way thread.c lays them out (chunk c holds 0x10 << c values at [1..]), for the first three chunks (FLS indexes 0-111), and names the FLS index it finds.

## Why (evidence, 0.2.180 source)
- loader.c:5317-5319 `if (NtCurrentTeb()->FlsSlots) for (k = 0; k < 128; k++) IOS_DP_CHECK( ((void **)NtCurrentTeb()->FlsSlots)[k], ...`
- include/winternl.h:300-304 `typedef struct _TEB_FLS_DATA { LIST_ENTRY fls_list_entry; void **fls_data_chunks[8]; }`; :606 `TEB_FLS_DATA *FlsSlots;`.
- thread.c:493-496 `fls_chunk_size` returns `0x10 << chunk_index`; :666-672 RtlFlsSetValue allocates `(fls_chunk_size( chunk_index ) + 1)` entries and stores at `[idx + 1]`.
- Whether the over-read can fault is unproven (it normally stays inside the heap).

## Games
None tied. UE5 (the reason for the probe, :5291-5292). Every x64 process runs it 12 times.

## Not done
E309's other parts (the `__madeira_sectest` self-test, the unswitched iat_life_sweep, the Theorafile tracer) are diagnostic leftovers that need an owner decision on removal; listed fix-later in the triage.

## Off switch
```
env.MADEIRA_DETACH_PROBE_FLS_WALK = 0
```
`0` restores the old 128-pointer loop. Unset or `1` = the chunk walk (default). Read once.
**ConfigCatalog:** new key MADEIRA_DETACH_PROBE_FLS_WALK (ntdll PE, default on). Regenerate the catalog.

Online: not searched (Madeira-local diagnostic).

Credit: none (own code; the chunk layout is Wine's thread.c, already in the tree).

## Test (iPad log)
- `[detach-probe] ml843   FlsData[N] = 0x... == EMULATOR STACK TOP` (if the value is in an FLS slot) where the old build could only print `FlsSlots[k]` hits from past the block.

## Needs rebuild of
ntdll PE (wine/dlls/ntdll, ARM64EC).
