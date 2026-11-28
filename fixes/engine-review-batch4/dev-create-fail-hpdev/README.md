# dev-create-fail-hpdev (engine review E344, marker ml-erE344)

## What
Device creation sets the global `g_hp_dev` (the device the texture-heap report and the memory line describe) before it checks that Metal gave a device and a queue. When that check fails, the device is freed, but `g_hp_dev` still pointed at it. The heap report and the memory line then read freed memory. Now the failure path clears `g_hp_dev` before `free(d)`, the same way device_Release already does.

## Why (pristine 0.2.180, madeira-d3d12/src/pe/madeira_d3d12.c)
- 21638 `g_hp_dev = d;`
- 21677-21680 `if (!d->mtl_device || !d->mtl_queue) {` ... `free(d);` ... `return E_FAIL;`
- 1125-1127 the heap report reads `g_hp_dev->ntheaps` and more; 10522 `g_hp_dev ? (LONG64)g_hp_dev->hp_total_bytes : 0`.
- 12093 (device_Release) `if (g_hp_dev == d) g_hp_dev = NULL;` is the existing pattern.

## Games
None reported. It only matters when Metal gives no device or queue (E344). The Metal objects and critical sections this path also leaks (E344) are not touched here.

## Off switch
None. The change is on the failure path only, where the old behaviour is a dangling pointer. Precedent: arg-ring-grow-check.

## Online
Nothing found (Madeira-local code).

## Credit
None.

## Test (iPad log)
Nothing new. After `[madeira-d3d12] no Metal device or queue available`, the next `ml1072 texture heaps` line is either absent or describes a live device.

## Needs rebuild of
madeira-d3d12 (PE side)
