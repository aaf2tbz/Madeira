# sampler-cache-grow (engine review E068, marker ml-erE068). Part of E068 only

## What
Identical CreateSampler descriptions share one Metal sampler through a per-device cache. The cache held 512 descriptions. Past that, every CreateSampler with a new description made a new Metal sampler, even when the same description came back. Each one is kept for the life of the process. So a game with more than 512 distinct descriptions grew without end. Now the cache doubles (64, 128, ...) up to 8192 descriptions. If it is full, the first 4 refusals are logged, then every 1000th. The `CreateSampler: the backend gave no argument-buffer sampler` line was printed on every failure; now it prints the first 16, then every 1000th, with a count.

**Not done (the other parts of E068), on purpose:**
- Typed-buffer and texture views kept until their resource dies. A descriptor holds the view's ID, not a reference (struct mad_descriptor field `UINT64 texture_view_id; /* texture resource id */` at 1420; comment at 391-393 "A descriptor heap stores resource IDs, not resource pointers"). Freeing a resource's oldest views would need proof that no descriptor in any heap, and no command buffer in flight, still holds that ID. That is a lifetime design, not a small fix.
- The libshare table keeping one reference per distinct library. This is what saves the duplicate libraries (5.1 GB in Ghost of Tsushima, comment 17716-17723), and `pso-share-libs = 0` already exists to compare. Trimming it needs a per-entry pipeline count. Its 128-bit hash key with no byte compare is a theoretical collision risk only. I left it.

## Why (pristine 0.2.180, madeira-d3d12/src/pe/madeira_d3d12.c)
- 16683 `#define MAD_SMP_CACHE_N 512`. 16701-16702 `calloc(MAD_SMP_CACHE_N, ...)` and `if (d->smp_cache && d->smp_cache_n < MAD_SMP_CACHE_N) {`. Past 512, the put does nothing.
- 16727-16731: a miss makes `MTLDevice_newSamplerState` and `mad_note_sampler`. 1160-1170 mad_note_sampler keeps it in d->samplers. 16754-16757 `The sampler object itself is kept alive by the device for the process's life.`
- 16734 `d3d12_log("[madeira-d3d12] CreateSampler: the backend gave no argument-buffer sampler\n");` has no counter.
- 12116 `free(d->smp_cache);` at device destroy also frees the grown table.

## Games
Cyberpunk 2077 and Subnautica 2: memory growth in long sessions could add to their out-of-memory and allocator failures. **Inferred, unproven.** No log I read shows the sampler count. iPhone is more at risk (lower memory limit).

## Off switch
```
env.MADEIRA_D3D12_SAMPLER_CACHE_GROW = 0
```
"0" gives a fixed 512-entry cache and the failure line on every call, as before. Unset, "1" or any other value gives the new behaviour. The value is read once and cached.

ConfigCatalog: new env key MADEIRA_D3D12_SAMPLER_CACHE_GROW (default on). The build thread needs to regenerate the catalog.

## Cost
Lookups stay a linear scan under the shared lock (16686-16694). With 8192 entries that is up to 8192 compares of the key (the bytes of WMTSamplerInfo before gpu_resource_id) per CreateSampler. That is only when a game really has that many descriptions. A hash index would remove that cost. It is not done here, to keep the change small.

## Online
https://github.com/KhronosGroup/MoltenVK/commit/a91a3d0 (MoltenVK removed maxSamplerAllocationCount limit), from the review's online check. It is related only. I did not read it, and no upstream fix exists for this Madeira cache. No code was taken.

## Credit
None (own code).

## Test (iPad log)
- Normally nothing new appears.
- `[madeira-d3d12] ml-erE068 sampler-cache: 8192 descriptions cached, no room for more; this sampler is not shared (k so far)` means the game has more than 8192 distinct descriptions. Report it, because then a hash table is needed.
- `CreateSampler: the backend gave no argument-buffer sampler (k so far)`: at most 16 lines, then one per 1000.

## Needs rebuild of
madeira-d3d12
