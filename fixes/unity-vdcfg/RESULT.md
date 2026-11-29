# RESULT unity-vdcfg (laptop, 0.2.180, after delphi-x87)

applies (after delphi-x87: Library.swift hunks fuzz 1/2, offset 28/32; placed correctly, checked)

Typecheck: whole-app swiftc -typecheck (xtool iOS SDK) with delphi-x87, steam-pin-client, dock-client-reseed, unity-vdcfg, quit-force applied together in that order: only the known baseline error (ContentView Squeeze iOS 17.5); no warnings in the patched files.

Review: PASS
- Set-or-unset every launch, key added to per_launch[] and to the session-end unset list: matches the FEX_X87REDUCEDPRECISION pattern. Skipped when madeira.cfg has its own line; a game's own line still wins.
- Overlap with engine batch 2 vdcfg-path-default (default ON in sysparams_ios.c, off only for 0/off/false/no): no conflict. With batch 2 in, unity-vdcfg is redundant but harmless (it sets 1 = on; unset = on). It only matters if batch 2 is dropped.
- Notes: Unity games whose UnityPlayer.dll is not beside the launch exe, and Dock starts, are not covered (author says so). No ConfigCatalog entry for env.MADEIRA_UNITY_VDCFG.
