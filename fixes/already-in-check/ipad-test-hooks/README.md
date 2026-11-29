# ipad-test-hooks (for 0.2.102), Nov 25 2026
Cameron OK'd Nov 25 ("yes", "just ipad nightly"). Test-only, our own design. Online: searched Appium/WDA deep-link and AFC house_arrest practice (webdriver.io deepLink docs, Appium forum "deep links with iOS real device", pymobiledevice3 afc); same pattern, nothing to copy. No related open/merged PR in the repos checked.

**Off switch / gate:** runs ONLY when bundle id = app.andromeda203.garnet9008 (iPad ID) AND `env.MADEIRA_IPAD_TEST_HOOKS = 1` in madeira.cfg (default off). iPhone/public builds ship the code, never run it (links get one log line `[ipad-hooks] ... ignored`). Off = exactly old behaviour.

## Hooks
1. `madeira://launch?steam=<appid>` starts that library game like Play (after JIT). Cold or warm start. One game per app run still applies.
2. Game's own log files (same finder Get Help uses, incl. games on the external SSD under C:\external) copied to `Documents/test-hooks/own-logs/<program>/` (files `NN-name`, `index.txt` with original paths, `done.txt` last). Done 15 s after every app start (last game played) and on `madeira://export-logs?steam=<appid>` (exact game). Copies only, tail 2 MB each, max 20, scrubbing not applied (test device). Madeira's own per-game log is already in Documents/logs/ and madeira-log.txt (AFC today).

## Files
`ipad-test-hooks.patch` (-p1, touches SavesAndShortcuts.swift, ContentView.swift, MadeiraApp.swift; no new file, no pbxproj change). Applies cleanly to 0.2.101 source (checked).
Build notes: gen-config-catalog needs `MADEIRA_IPAD_TEST_HOOKS` picked up from SavesAndShortcuts.swift. Not compiled (no Swift compiler here).
