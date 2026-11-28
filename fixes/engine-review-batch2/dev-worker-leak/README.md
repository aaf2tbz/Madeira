# dev-worker-leak (engine review E343, part8d top finding #2, marker ml-erE343)

## What
When the device is destroyed, device_Release tells the fence worker (and then the retire worker) to stop, and waits up to 10 s for each. Before this patch the result of that wait was ignored: when a worker was still running (a GPU hang, or a long job queue), the device memory, its locks, gpu_event and the Metal queue were freed anyway while the worker kept using them. Now, if a wait times out, Madeira writes a log line and leaves the device allocated (leaks it) instead of freeing memory a live thread still reads. A GPU hang at teardown therefore stays a hang in the logs. It no longer turns into a crash inside the fence worker.

Not done, on purpose: the review also suggests checking fence_quit inside the worker's 50 ms stall loop and dropping the queued jobs. Breaking out there would retire command buffers and signal fences for GPU work that has not finished. A command buffer that ends in Error already breaks the loop (F:11104-11117). So I left the worker alone.

## Why (pristine 0.2.180, madeira-d3d12/src/pe/madeira_d3d12.c)
- F:12080 `WaitForSingleObject(d->fence_thread, 10000);`, then F:12081 `CloseHandle(d->fence_thread); CloseHandle(d->fence_wake);`. The return value is not read.
- F:12087-12088 does the same for retire_thread.
- F:11093 `if (d->fence_quit) return 0;   /* ml1064 */` is reached only when the queue is empty (`!have`).
- F:11098 `while (job.serial && !MTLSharedEvent_waitUntilSignaledValue(d->gpu_event, job.serial, 50)) {` has no quit check.
- After the waits, F:12109 releases gpu_event, F:12110 deletes fence_lock, and F:12120 calls `free(d)`.

## Games
None reported. Inferred: any device re-creation or exit during a GPU hang (the ml1064 case in the comment at F:12074-12076 is a device re-created on the way back to the menu). Unproven.

## Off switch
```
env.MADEIRA_D3D12_DEV_LEAK_ON_HANG = 0
```
"0" frees the device after the timeout, as before. Unset or "1" (or any other value) leaks it and logs. The value is read once, the first time a wait times out.

ConfigCatalog: new env key MADEIRA_D3D12_DEV_LEAK_ON_HANG (default on). The build thread needs to regenerate the catalog.

## Online
Nothing found. I searched for this teardown pattern in vkd3d-proton and DXMT discussions and found nothing about a worker timing out at device destruction. No code was copied from anywhere.

## Credit
None.

## Test (iPad log)
Normally there is no change: the device teardown still logs `destroyed Device` (the device's name). After a GPU hang at device re-creation or exit, look for `[madeira-d3d12] ml-erE343 <name>: fence worker still running after 10 s (N job(s) queued, GPU at X, committed Y); the device is kept, not freed`, or the retire-worker version. You should not see a crash in mad_fence_worker after it.

## Needs rebuild of
madeira-d3d12

## Order
child-devref (E342) is written on top of this patch: apply dev-worker-leak first.
