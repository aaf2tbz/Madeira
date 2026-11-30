# RESULT: external-launch-async (laptop, 2026-11-30T06:41Z; second review, independent)

- **Apply**: PASS at fuzz 0 on 0.2.182. No 182 step touches MadeiraApp.swift or ExternalDrives.swift.
- **Typecheck**: 0 new errors.
- **Off switch**: `MadeiraConfig.flag("MADEIRA_EXTERNAL_LAUNCH_ASYNC")` (ExternalDrives.swift:133), default on. Off brings back the old code word for word.

## Review: PASS WITH NOTES
1. Concurrency: the same pattern as startWineserver. Swift 5 mode has no isolation check, so it really runs on the new thread. It wrote @Published `mounted`/`folders`/`notePending` off main. **Fixed in fix/build-0.2.183 step 32**: those writes and publishOpened now run on main.
2. The lock is a plain NSLock with lock(before: 12 s), released by defer. There is no deadlock, and main never takes it while the switch is on.
   - One drive path is left on main: finishDeepSearch → refreshSteam → validateRoot. It runs only after the drive answered.
3. A late add (after 20 s) still saves consistently, and adding twice cannot make a duplicate. But a late success does not refresh the Steam list (suggest `SteamGamesModel.shared.refresh()` on main).
4. Still racing after step 32 (rare windows): refreshSteam/deep-search sets and SteamOwnedLibrary.externalStorageReconnected's `cloud` are written off main, as on the old wineserver path.
5. Players without a drive: low risk.
