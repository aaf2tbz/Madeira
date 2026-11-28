# arg-ring-grow-check (engine review E060, marker ml-erE060)

## What
When a command list needs another argument-ring chunk, Madeira grew three arrays (the chunk buffers, their CPU addresses and their GPU addresses) with three plain `realloc` calls. It grew them by one entry each time and checked none of them. If memory ran out, the next line wrote through NULL, which crashes, and the old block was lost. Now the three arrays grow with the file's existing `mad_grow` helper. That helper doubles the size and keeps the old block when it fails. If any of the three fails, the chunk is released and the function returns 0. Every caller already handles 0 (it is the same result as "no chunk could be had"). The first 8 such failures are logged.

## Why (pristine 0.2.180, madeira-d3d12/src/pe/madeira_d3d12.c)
- 4887-4889 `l->rings = realloc(l->rings, (l->nrings + 1) * sizeof *l->rings);` and the same for ring_cpu and ring_gpu. Then 4890 writes into all three.
- 552-562 `mad_grow`: `if (!n) return 0;` keeps *arr on failure and doubles the capacity.
- The callers handle 0: 4915 `if (chunk >= l->nrings && !mad_list_ring_grow(e)) return 0;`, 5060 `... return root;` and 5742 `... return 0;`.
- A chunk is counted in g_ring_chunks when it is made (4810). Releasing it with a decrement matches what mad_ring_pool_put does at 4880.
- struct mad_list comes from calloc (12185, 14253, 21018), so the new `ring_cap` starts at 0. The arrays are freed only when the list is destroyed (2025), so ring_cap never goes stale.

## Games
Cyberpunk 2077 and Subnautica 2 under memory pressure (mostly iPhone): **inferred.** A failed realloc is not logged today, and no log shows a crash in this function.

## Off switch
None. The old behaviour on the failure path is a write through NULL, which nothing should switch back to. On success the three arrays hold the same entries in the same order as before. They are simply allocated in doubling steps (64, 128, ...) instead of +1. So there is no behaviour to restore. (Brief rule 3: this is a crash-path fix with no change when allocation succeeds.)

## Online
Nothing found. The review's online check searched "dxmt realloc NULL" and "argument ring". This code is Madeira-local.

## Credit
None (own code).

## Test (iPad log)
- Normally nothing new appears.
- Under out-of-memory: `[madeira-d3d12] ml-erE060 argument ring: out of memory growing a list's chunk table (N chunks); handled as when no chunk can be had` instead of a crash in mad_list_ring_grow.

## Needs rebuild of
madeira-d3d12
