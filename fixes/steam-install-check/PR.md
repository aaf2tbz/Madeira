# steam-install-check (queue for the build AFTER 181, not 181)

**Why (proven, Fallout 4, iPad, Nov 28-29 2026):** Fallout 4's install record (appmanifest_377160.acf) listed 100.9 GB installed (SizeOnDisk) and depots 377161/377163/377164, but the folder held 62.67 GB: only the High Res Texture Pack plus the exe. No Fallout4.esm, no "Fallout4 - *.ba2" (log: c0000034 on Fallout4 - Startup/Shaders/Interface.ba2). The game then failed to load Interface/Objects/LoadScreen/LoadScreen02.nif and crashed on the null result (Fallout4.exe+0x99a595, read at 0x20). Madeira said nothing. Cameron: all games on the drive were copied from a PC (PC Steam mid-update is the likely route; unproven).

**Change:** `SteamInstallFiles.shortfall(...)` (Foundation only) compares the record's `SizeOnDisk` with the file sizes under common/<installdir>. It reports only a big gap: folder under 70 % of the record AND at least 1 GB missing AND record at least 2 GB. It gives up (nil, no warning) if the walk exceeds 300,000 entries or 2 s, or if the folder is unreadable. In `launchLibraryEntry`, before a Steam game starts through Dock, a gap logs `[install-check] app=... record=... found=... missing=...` and shows a message once per game per app run: "<game> may be missing files ... choose Repair installed files (or Steam's Verify) ... Press Play again to start it anyway." The second Play starts the game.

**Off switch:** `env.MADEIRA_INSTALL_CHECK = 0` in madeira.cfg (default on; app-side flag, MadeiraConfig.flag). Off = exactly the old behaviour (the walk is not even run).

**Not touched:** downloads, Dock validation, game launch itself, direct-start Steam games (`startsSteamGameDirectly`) and non-Steam games.

**Test:** on a Steam game with the record intact: no message, no log line. Fallout 4 as found on the iPad (or any game with a folder renamed/partly removed so it holds under 70 %): message once, log line, Play again starts. With `env.MADEIRA_INSTALL_CHECK = 0`: no message.
**Not compiled, not run on a device** (no swiftc on the authoring machine); `patch -p1 --dry-run` is clean on the 0.2.180 source.
