# steam-pin-client (Fix games not finding Steam thread, 2026-11-28)
Ours. Swift only: ContentView.swift (prepareSteamLaunch), SteamRuntime.swift (SteamRuntimeFiles.isPinnedClient). Base 0.2.180. Apply with `patch -p1` from the folder holding app/ (diff paths a/app/Madeira/..).
**Problem (PROVEN):** 49 kept Get Help reports Nov 22-27 (0.2.75, 0.2.95, 0.2.180) show session-client-adapter=0, session-unsupported-client=1, probe-result=30, client-pe-timestamp=1794535322 (Nov 13 2026). Dock accepts only two exact client builds (client_layout.c). Reports: reports/dock-unsupported-client-nov13-2026-11-28.md.
**Candidate cause (UNPROVEN):** the generated steam-launch.bat starts steam.exe without -nobootstrapperupdate, so Valve's bootstrapper can move the client to a newer build. Only Big Picture pins (Library.swift ~795).
**Fix:** while C:\Program Files (x86)\Steam\steamclient64.dll is exactly the pinned build (SteamRuntimeFiles.clientSHA256), add `-nobootstrapperupdate` to that bat line (NOT -skipinitialbootstrap: second review: Dock folder has no web helper, skipping the initial bootstrap could stop the desktop start). Log line `[steam-pin-client]`.
**Off switch:** `env.MADEIRA_STEAM_PIN_CLIENT = 0` (madeira.cfg; on by default).
**Does not help:** prefixes already on the Nov 13 client (see reseed design in the report). Not compiled for iOS, not device-tested.
**Golden games:** any Dock Steam game (Fallout NV, Undertale) must still start; Steam desktop start must still reach the client window.
