# Review: external-launch-async (independent, not the author)

Verdict (revision 2): OK to queue. Problems 1, 2, 4 and the Add-button part of 8 are fixed in the revised patch. Problems 3 and 5 are accepted as limits by the coordinator.

## Files touched
- app/Madeira/ExternalDrives.swift (gate, mountAllAtLaunch, addAtPick, `adding` UI, fileImporter callback)
- app/Madeira/MadeiraApp.swift (.onAppear line ~71)

## Other users of those paths (0.2.181 source)
- mountAll callers: MadeiraApp.swift:71, ContentView.swift:4326 (startWineserver, own thread, 10 s wait), ContentView.swift:4336 (MADEIRA_EXTERNAL_MOUNT_WAIT=0 branch, runs on startWineserver's thread, which is a View method, so main).
- add(): only ExternalDrives.swift:684 (picker).
- Readers of state mountAll/add write: `folders`/`mounted` (@Published) read by ExternalDrivesSection, BatchMove.swift (427, 477), SteamGames.swift:1374, Library.swift:1761 (`roots`, via relativeToDrive); static locked state (steamLibraries, steamInstallLibrary, steamInstallMissing) read by DockInstallers 953/1018, Library 826, MadeiraDock 113/169, SteamGames 1564.

## Must-not-break invariants
1. Drives are linked into dosdevices before wineserver_start (mountAll "must run before the wineserver starts").
2. Off switch MADEIRA_EXTERNAL_LAUNCH_ASYNC=0 = old code exactly.
3. No main-thread wait on the FileProvider daemon (the bug).
4. Unplugged drive: open fails fast, "Not connected", no error UI.
5. startWineserver 10 s wait unchanged.
6. folders/mounted/Steam libraries consistent for UI and Dock.
7. Picker: done fires once; no duplicate registration of one folder.

## Golden games to run
- Fallout: New Vegas on the external drive, drive plugged in (cold launch, then start game at once, within ~2 s of the library appearing) and unplugged.
- A Steam game installed on the drive (library list shows it installed after launch; Steam detail page not "drive missing").
- A non-Steam library entry on the drive (exe path resolves via relativeToDrive).
- Picker add of a fresh folder, then "Find games" sheet.
- Off switch = 0 repeat of cold launch and picker.

## Concrete problems
1. COMPILE (likely error, even Swift 5 mode): ExternalDrives.swift ~l.141 `let mount = { ExternalDrives.shared.mountAll() }` inside `nonisolated static func`. The closure is nonisolated, so a synchronous call to the @MainActor `mountAll` is "call to main actor-isolated instance method in a synchronous nonisolated context". The startWineserver pattern (ContentView:4309, a View method) compiles only because its closure inherits MainActor isolation. It is NOT the same context. Fix: make mountAllAtLaunch `@MainActor`-called (it is called from body/onAppear anyway) so the closure is MainActor-inferred, or drop @MainActor from mountAll, or use the identical pattern inside a @MainActor func.
2. COMPILE (risk): picker callback in ExternalDrivesSection: `addAtPick(url) { failure in adding = false; self.error = ...; scanning = ... }` is passed as `@escaping @Sendable`. It mutates MainActor view state (@State) from a Sendable closure, which is an isolation error or warning depending on the SDK. Declare `done: @escaping @MainActor @Sendable (Error?) -> Void` and call it from DispatchQueue.main.async via `MainActor.assumeIsolated` or `Task { @MainActor in }`. Also `let work = { try ... add(url) }` captured by `Thread {}` (non-Sendable closure capture, warning only).
3. THREADING (regression): mountAll and add mutate @Published `mounted`/`folders` (save() sets `folders`) and plain vars (deepCache, notePending, deepRunning) from a background thread. Before, launch and picker ran on main; only the Game-start path was off-main. Now it happens on EVERY launch with a drive plugged in, while SwiftUI reads `drives.mounted`/`folders` on main. Expect "Publishing changes from background threads" and possible data races (`remove` is @MainActor and not behind the gate). Fix: do the slow resolve/validate off-main, then apply `mounted`/`folders`/publishOpened on main; or at least hop the @Published sets to main.
4. STALE UI (behaviour change): mountAll ends with refreshSteam(), which only updates the locked static lists. It does not call SteamGamesModel.shared.refresh() (that is only at ExternalDrives.swift:548 and the picker). The README's "a late drive appears when mountAll ends" is true only for the Settings drive row. The Steam games list, `steamInstallMissing` consumers (SteamGames.swift:1564) and Library entries on the drive can be built before the drive is mounted and stay "missing" until some other refresh. Previously mount finished before first render. Fix: call SteamGamesModel.shared.refresh() (and Dock refresh) on main at the end of mountAllAtLaunch.
5. RACE with game start: a launch mountAll that is slow holds openGate. startWineserver's mountAll then waits on the gate up to 12 s but its caller waits only 10 s, so Wine starts without the drive link (invariant 1) and the later mount skips or links too late. Before, the main-thread mount always finished first. A quick tap on a game on the drive right after launch can fail. Fix: have startWineserver wait for the launch mount (shared semaphore/flag) or gate wait <= 10 s and log clearly.
6. GATE (lock misuse check): lock(before:) / defer unlock is in the same function and thread; the early return occurs before the defer, so no double or missing unlock. OK. But a stuck resolve holds the gate forever, so every later mountAll/add costs 12 s then is skipped (mountAll off-main: harmless; add: error "Another drive is still opening"). Stuck mount cannot be recovered until app restart. Acceptable, but say so.
7. MAIN BLOCK 12 s: with the gate on, the only main-thread caller left is ContentView:4336 (MADEIRA_EXTERNAL_MOUNT_WAIT=0 branch). With a stuck launch mount it now blocks main up to 12 s (previously until the hang ended, i.e. forever). Not worse, but not "no main waits". Normal paths (launch, picker, startWineserver thread) never block main.
8. PICKER: timeout fires `finish(error)` at 20 s while add() may still complete later: the drive then registers silently, UI shows an error, no SteamGamesModel.refresh/scanning, and a retry hits "That folder is already registered" (or mounted check). Once-only guard is correct (NSLock Once, fire() atomic). `adding` is reset only in `done`, which always fires once (success, error, or timeout), so it cannot stick. The "Add drive or folder" button is not disabled while `adding`, so a second pick can start; gate serializes it but UI shows two pending. Disable the button while adding. Security scope: url.startAccessing happens inside add() on the worker thread; on timeout nothing stops it.
9. bookmarkData() off main thread: README lists Apple thread 704046 as unread; test on device (picker add must work on a real drive).
10. OFF SWITCH: flag via MadeiraConfig.flag, default on, "0/off/no/false" off. With off, `gated` is false, defer no-op, `.onAppear` and fileImporter use the old statements verbatim. Restores old behaviour, except one cosmetic: the old picker inline code is duplicated, fine. OK.

## Verdict
NOT OK: probable compile error (problem 1) and off-main @Published mutation on every launch (problem 3); also fix the Steam refresh (4) and game-start race (5) before queueing.

## Re-review (revision 2)
- 1 fixed: mountAllAtLaunch and addAtPick are `@MainActor static`, closure inherits MainActor, same as startWineserver. Thread{} capturing it is a Swift 5 warning at most.
- 2 fixed: `done` is `@MainActor`; finish hops with `Task { @MainActor }`.
- 4 fixed: mountAll ends with `Task { @MainActor in SteamGamesModel.shared.refresh() }` when gated (l.215).
- 8 partly fixed: Add button `.disabled(adding)` (l.727). The `.padRow("drive-add")` gamepad action is not gated, so a second pick via gamepad is still possible (the gate serializes it). Timeout-then-late-add still shows an error with no refresh (accepted).
- 3 (off-main @Published writes every launch) and 5 (gate 12 s vs 10 s wait) accepted limits; watch the device log for "Publishing changes from background threads" and test a game start right after launch.
- Still unproven until compiled: laptop compile check, and bookmarkData() off main on a real drive.

Verdict: OK to queue
