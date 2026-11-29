# RESULT steam-pin-client (laptop, 0.2.180)

applies (p1 clean)

Typecheck: whole-app swiftc -typecheck (xtool iOS SDK) with delphi-x87, steam-pin-client, dock-client-reseed, unity-vdcfg, quit-force applied together in that order: only the known baseline error (ContentView Squeeze iOS 17.5); no warnings in the patched files.

Review: PASS
- The API review's force-unwrap worry is a false alarm: winDir comes from the same `candidates` array through the guard just above, so `candidates.first(where: { $0.0 == winDir })!` always matches. (Tidier: `guard let (winDir, steamUnix) = ...`.)
- Only `-nobootstrapperupdate` is added, only when steamclient64.dll hashes to clientSHA256; otherwise the bat line is byte-identical. REVIEW.md's top lines ("two flags", -skipinitialbootstrap risk) are stale.
- Notes: (1) prepareSteamLaunch runs from a ContentView button (main thread); SHA256 of the ~tens of MB DLL is a short hitch per desktop Steam start, not cached. Acceptable, could move off main later. (2) No ConfigCatalog entry for env.MADEIRA_STEAM_PIN_CLIENT (regenerate on the PC). (3) Whether the flag stops the client moving is unproven: device test.
