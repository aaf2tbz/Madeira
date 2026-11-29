# RESULT quit-force (laptop, 0.2.180)

applies (p1 clean; offset 51 after delphi-x87 + unity-vdcfg)

Typecheck: whole-app swiftc -typecheck (xtool iOS SDK) with delphi-x87, steam-pin-client, dock-client-reseed, unity-vdcfg, quit-force applied together in that order: only the known baseline error (ContentView Squeeze iOS 17.5); no warnings in the patched files.

Review: FAIL (one-line fix)
- Real: the off switch does not work from a game's config, though README and the comment say it does. MadeiraConfig.get reads madeira.cfg only (MadeiraConfig.all() -> url = Documents/madeira.cfg); a game's own lines are MadeiraConfig.gameValue(_:). Fix:
  `let off = (MadeiraConfig.gameValue("env.MADEIRA_QUIT_FORCE_EXIT") ?? MadeiraConfig.get("env.MADEIRA_QUIT_FORCE_EXIT")) == "0"` and `if !dock, !off { ... }`. (Read at Quit time, while MADEIRA_CFG_GAME still names the game's file.)
- OK: timer on main queue, exit(0) same as the force-close item; Dock sessions skipped; guard re-checks wine_process_is_running() at fire time. Two Quit taps make two timers; harmless.
- Note: no ConfigCatalog entry for env.MADEIRA_QUIT_FORCE_EXIT. Device test still needed (BD2).


## quit-force-2 (2026-11-29T05:02Z)
applies (offset 51 after delphi-x87 + unity-vdcfg)
Typecheck: whole-app swiftc -typecheck (xtool iOS SDK) on 0.2.180 with delphi-x87, unity-vdcfg, quit-force-2, steam-free-popup, stores-desktop-button, library-select applied in that order: only the known baseline error (Squeeze iOS 17.5); no warnings in the patched files.

Review: PASS. The off switch now reads the game's own config first (MadeiraConfig.gameValue ?? MadeiraConfig.get), which was the one FAIL item. Rest unchanged. Still needs the BD2 device test.
