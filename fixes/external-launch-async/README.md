# external-launch-async

**Symptom:** Madeira 0.2.182 (iPad16,8, iPadOS 27.0.1) is killed at launch while Cameron's exFAT drive is plugged in. Fine with the drive unplugged.
**Proof (crash reports Madeira-2026-11-29-215430.ips and -215452.ips, Nov 29 MT):** `0x8BADF00D ... scene-create watchdog transgression ... exhausted real (wall clock) time allowance of 19.63 seconds`. The main thread stack is `xpc_connection_send_message_with_reply_sync` <- `FPDaemonConnection documentURLFromBookmarkableString` <- `URL.init(resolvingBookmarkData:)` <- `ExternalDrives.mountAll()` <- closure in `MadeiraApp.body.getter` (the WindowGroup `.onAppear`). Same stack in both reports.
**Files:** app/Madeira/MadeiraApp.swift, app/Madeira/ExternalDrives.swift. Base: 0.2.181 (the 182 source is not in project files; build thread must apply to the 182/183 tree, these two files had no external-mount-wait changes beyond the log lines).
**Off switch:** `env.MADEIRA_EXTERNAL_LAUNCH_ASYNC = 0` restores the old main-thread calls (launch and picker). Default on.

## What it changes
1. Launch: `.onAppear` calls `ExternalDrives.mountAllAtLaunch()`, which runs mountAll on its own thread and returns at once. Nothing waits. A drive that answers late appears when mountAll ends (it already ends with refreshSteam and the Steam cloud retry). One that never answers stays "Not connected".
2. Folder picker (Settings > External drives > Add): `add()` runs on its own thread; the UI shows "Opening the drive…" and gives up waiting after 20 s with an error. (Before, bookmarkData, the marker-file write and the Steam scan all ran on the main thread inside the picker callback.)
3. mountAll and add share one lock, waited on for at most 12 s, so two opens never run together and nobody waits behind a stuck one forever. The wineserver path (external-mount-wait, 10 s) is unchanged.
A stale bookmark or a missing provider was already handled by the catch in mountAll (log line `unavailable: No valid file provider...` then unlink); that stays.

## Does plugging the drive in AFTER Madeira is open avoid the hang on 182?
For the launch hang: yes (checked in code, 0.2.181 source). `mountAll()` has only three callers: MadeiraApp `.onAppear` (once per window appearance), startWineserver (ContentView ~4326, on a thread, 10 s wait), and ContentView 4336 (the off-switch path). Nothing re-mounts on a plug-in event. With the drive absent at launch, the log shows the open fails in 7 ms (21:55:14.156). Caveats: starting a game while the drive is plugged in runs mountAll again with the 10 s wait, so a hung drive then costs 10 s and Wine starts without it; and any main-thread read of an opened drive path after that is not covered by this patch (the earlier 0x8BADF00D of Nov 17 was one, fixed by verify-cache). The `.onAppear` can also run again if the window is recreated.

## Unproven / limits
- The 21:56 "Madeira is closing (iOS asked it to end)" after the file picker: the log shows the picker opened at 21:56:14, Madeira went inactive 21:56:21 and background 21:56:22, no add line at all. Whether the picker, the Files app crash, or the user caused the end is UNPROVEN. This patch does not touch the picker UI itself (Apple's process). It only stops our callback from blocking after a pick.
- The 21:59 log has only 3 lines before the file ends: UNPROVEN whether that is another hang (no crash report for it was attached).
- Underlying block in the FileProvider daemon is not fixed; only Madeira stops waiting on it.
- Compile risk: calling the @MainActor mountAll from a non-isolated Thread closure copies the exact pattern already in startWineserver; must be confirmed by the laptop compile check. `bookmarkData()` off the main thread: an Apple forum thread (704046) is titled "Calling bookmarkData() from a different thread produces error"; not read, test on device.
- @Published `mounted`/`folders` get set from the background thread (same as the existing wineserver path).

**Online:** Apple Developer Forums, "URLByResolvingBookmarkData blocking (with Dropbox file provider)" https://developer.apple.com/forums/thread/89666 (resolving a bookmark blocks when the provider does not answer); "Security scoped bookmark and external drives" https://developer.apple.com/forums/thread/720636; "Is it possible to re-access external storage ... disconnected and reconnected" https://developer.apple.com/forums/thread/750286; "Calling bookmarkData() from a different thread produces error" https://developer.apple.com/forums/thread/704046. I only saw search-result titles, not the page text, except what external-mount-wait's README already quoted. No open Wine/FEX/DXMT/MoltenVK PR is relevant (iOS file-provider issue, not an engine one); not searched.

## Test
- Drive plugged in, force-quit, launch: expect `[external] <id>: opening` and the UI up at once, no 0x8BADF00D. Then `opened` or `unavailable`.
- Unplugged: same as before.
- Add a folder from the picker: "Opening the drive…" then the games sheet.
- Off: set the switch to 0, old behaviour.
- Golden games: Fallout NV with the drive plugged in and unplugged.
