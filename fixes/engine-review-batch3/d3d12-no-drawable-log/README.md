# d3d12-no-drawable-log: count dropped frames when the layer gives no drawable (engine review E067, log part only)

## What
When the Metal layer gives Present no drawable, the frame is dropped. Before this patch, that was logged only the first 3 times in the whole run. Now the first 3 times are logged and then every 300th, and each line carries a running count and the present number. If frames keep being dropped (a black screen), the log shows it.

The other two parts of E067 are **not** changed here. The reasons are below.

## Why (pristine 0.2.180, madeira-d3d12/src/pe/madeira_d3d12.c)
- :22231-22232 `static unsigned said;` `if (said++ < 3) d3d12_log("[madeira-d3d12] Present: the layer gave no drawable\n");`. After that, :22234 returns without logging (`/* a dropped frame, not an error the application can act on */`).

## Parts of E067 not fixed, and why
- **SyncInterval 0 -> display sync off: not possible on iOS.** `(void)sync;` (:22084) and `props.display_sync_enabled = true;` (:21819) are as the finding says. But winemetal sets `layer.displaySyncEnabled` only `#if !TARGET_OS_IOS` (dxmt/src/winemetal/unix/winemetal_unix.c:4624-4626), and on iOS it reports `display_sync_enabled = true; /* iOS always syncs to display refresh. */` (:4670). Changing the flag would have no effect on the device.
- **SyncInterval 2+ (30 fps): left alone.** It could be done with the existing MTLCommandBuffer_presentDrawableAfterMinimumDuration (winemetal.h:1687). But that changes frame pacing, the finding names no game that asks for interval 2, and it needs a device test. A separate item would be better.
- **Latency waitable: left alone.** The comment at :22578-22579 ("presentation never applies back-pressure") is out of date. Present already waits for the GPU to finish frame N-latency (ml1070, :22172-22192, `MTLSharedEvent_waitUntilSignaledValue(dv->gpu_event, need, 1000)`), so frames are bounded. Making the event a real auto-reset event or semaphore needs a signal from GPU completion. This file has none for the swapchain, and the change carries the deadlock and pacing risk the finding marks as "Risk: medium". It is not a small fix, and it is not tied to any reported crash or black screen.

## Games
R.E.P.O., Deep Rock Galactic, Grounded: inferred only. The line gives no fix. It shows whether a black screen comes from dropped drawables, which the old 3-line cap hid.

## Off switch
None. This is a log-only change, and the game behaves exactly as before. (The line is d3d12_log, so it follows the existing log settings.)

## Online
- dxmt commits c96215c and 019f63f (https://github.com/3Shain/dxmt/commit/c96215c, https://github.com/3Shain/dxmt/commit/019f63f).
- vkd3d-proton commit 715eca1 (https://github.com/HansKristian-Work/vkd3d-proton/commit/715eca1).
- These are the upstream frame-latency/waitable work named in the finding's online note. I did not use them, because the waitable part is not done here. Nothing was found online about the no-drawable log itself.

## Credit
None.

## Test (iPad log)
`[madeira-d3d12] Present: the layer gave no drawable (N frames dropped so far, present #P)`. If N reaches 300, 600 and so on during a black screen, the frames are being dropped at nextDrawable.

## Needs rebuild of
madeira-d3d12
