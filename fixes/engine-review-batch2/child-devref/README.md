# child-devref (engine review E342, part8d top finding #1, marker ml-erE342)

## What
In D3D12 every child object keeps its device alive. In Madeira none did: resources, command queues and heaps stored a raw device pointer. If a game released the device before them, their own Release then went into freed device memory: deleted critical sections and a freed view map. With this patch, every resource, command queue and heap holds one reference on its device, and drops it at the very end of its own teardown. So the device is destroyed only after the last of them is gone.

These three are the children whose destroy path reads the device. The others are not changed: fences, lists, allocators, PSOs, descriptor heaps, query heaps, command signatures and root signatures. Their Release functions do not touch the device (fence_Release F:1668-1673, list_Release F:2017-2028, heap_Release F:15484-15496, pso_Release F:15564-15586, qheap_Release F:14287-14291, and the rest use mad_release F:1606).

The last child can now be released on the fence or retire worker thread. An occlusion-query resolve releases its destination there: mad_cb_retire, F:10881 to mad_vis_retire, then mad_vis_complete, F:14507 `ID3D12Resource_Release((ID3D12Resource *)r->dst);`. That would make the device's teardown run on the worker it waits for. So device_Release now remembers the two workers' thread ids. When the final release happens on one of them, teardown is handed to a short-lived thread of its own. If that thread cannot be created, teardown runs in place, as before. With dev-worker-leak applied, the device is then kept rather than freed.

## Why (pristine 0.2.180, madeira-d3d12/src/pe/madeira_d3d12.c)
- F:12072 `LONG n = InterlockedDecrement(&d->refs);`, then F:12117-12120 `DeleteCriticalSection(&d->live_lock);` `DeleteCriticalSection(&d->view_lock); free(d->vmap);` ... `free(d);`
- F:14791-14797 res_Release: `struct mad_device *vd = (struct mad_device *)r->owner;` ... `EnterCriticalSection(&vd->view_lock);` ... `mad_vmap_del_locked(...)`. F:14781-14788 also takes `dd->list_lock`.
- F:2172-2187 queue_Release: `struct mad_device *d = q->device;` ... `EnterCriticalSection(&d->live_lock);`
- F:15363-15371 memheap_Release: `EnterCriticalSection(&hd->heap_lock);` ... `mad_mheap_reclaim(hd, 0);`
- Only device_AddRef (F:12069) ever adds a reference to the device.

## Games
None reported. Inferred: a device re-created on the way back to the menu or at a settings change (the ml1064 case, comment F:12074-12076), and games that free the device first at exit. Without the patch they would crash in res_Release. Unproven.

## Off switch
```
env.MADEIRA_D3D12_CHILD_DEVREF = 0
```
"0" takes no references, as before. Each object records whether it took one (`dev_ref`), so Release never drops a reference that was not taken. Unset or "1" (or any other value) gives the new behaviour. The value is read once and cached. The worker-thread hand-off in device_Release has no switch: without child references the last device release never happens on a worker.

ConfigCatalog: new env key MADEIRA_D3D12_CHILD_DEVREF (default on). The build thread needs to regenerate the catalog.

## Online
vkd3d-proton (LGPL-2.1) gives every child a device reference (`d3d12_device_add_ref(... ->device = device)` in libs/vkd3d/command.c and resource.c, https://github.com/HansKristian-Work/vkd3d-proton). Only the idea was taken, no code. Microsoft's ID3D12DeviceChild page (https://learn.microsoft.com/en-us/windows/win32/api/d3d12/nn-d3d12-id3d12devicechild) does not state the rule. I found nothing about Madeira.

## Credit
Design idea from vkd3d-proton (LGPL-2.1). No code copied.

## Test (iPad log)
- The `destroyed Device`-style line (`[madeira-d3d12] destroyed <device name>`) now comes after the `destroyed CommandQueue` lines and after the last resources, not before them.
- No access violation in res_Release / queue_Release when a game re-creates its device.
- If a game leaks resources, it now also leaks its device (no `destroyed` line for the device). That is the correct D3D12 behaviour, but it means a little more memory stays in use for games that do this. Watch the memory line after a settings change.

## Needs rebuild of
madeira-d3d12

## Order
Apply after dev-worker-leak (its hunk at the top of device_Release is next to that patch's). It does not apply on bare pristine.
