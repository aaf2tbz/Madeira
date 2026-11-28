# REVIEW: halo-steam-compat-appid (author's notes)
- Why: pp-valve-wine-picks 0001 (Valve's msi HACK for Halo MCC's redistributable installers) only acts when STEAM_COMPAT_APP_ID = 976730. Proton sets that variable; Madeira never did, so the HACK could not fire. The game config's env lines reach the Wine processes, including the installers MCC starts.
- Nothing else in our Wine, app or dock reads STEAM_COMPAT_APP_ID (searched wine/dlls, wine/programs, wine/loader, app), so the line has no other effect.
- New list, matched by App ID 976730, folder "halo the master chief collection", programs mcclauncher.exe / mcc-win64-shipping.exe. It replaces the standard list for Halo only (same EC_HOOK_TRACE line); a player's own config keeps its lines and gets the new one through recommended-merge.
- Test edits: id set, recognised-once loop, no-fork-defaults tuple, counts 75 titles / 104 lists, SteamTitle count +5.
- That the installer's Windows-version check is Halo's wall is unproven.
