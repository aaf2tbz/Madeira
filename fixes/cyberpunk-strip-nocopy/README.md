# cyberpunk-strip-nocopy: remove the launcher-crashing NOCOPY line from Cyberpunk's config (for build 183)

Thread "Fix Cyberpunk not launching", Nov 29 2026. Base: source/madeira-0.2.181. Swift only (GameRecommendationsApply.swift + one ConfigCatalog line). Not compiled (no Swift here), not device-tested.

## Evidence
- 0.2.181 iPad16,8, log madeira-last-game-log_cyberpunk-14-12.txt (14:12:49): config had `env.MADEIRA_X64_IMAGE_NOCOPY = 1` + `pool-split = 1`; `[crash-report] 64-bit guest, exception 0xc0000005 at 0x00000071f1d17cfe (PocoFoundation.dll+0x27cfe), thread 0xfc, process redprelauncher.exe` / `access violation: read of 0x0000000000000004`; ledger: "Stop on the starting screen, Windows error 0xC0000005 (redprelauncher.exe)".
- Same fault on 0.2.180 (Nov 27-28 sweep, memory note cyberpunk-2026-11-28); without NOCOPY the game reached the title screen (run 5c).
- Writer of the line: `JITPoolAuto.lines` (LibraryBCD.swift) adds pool-split + NOCOPY to ANY library game whose JIT pool ran out (Library.swift:2067). Which run wrote it into Cameron's Cyberpunk config: unproven. List v2 (in 181) has no NOCOPY but only applies to a config Madeira wrote itself/untouched, so an old config keeps it.

## Change
`GameRecommendations.prepare` (runs when the library opens/saves) calls `stripLauncherNoCopy`: Cyberpunk list only, config has `pool-low = 1` and `NOCOPY = 1` -> delete that line, and add `env.MADEIRA_JIT_POOL_AUTO = 0` if the game has no value for it (so the auto-fixer does not re-add it). Logs `[strip-nocopy] ...`.

## Off switch
madeira.cfg `env.MADEIRA_STRIP_LAUNCHER_NOCOPY = 0`.

## Not done / limits
- Other games with the auto-added NOCOPY are untouched; whether NOCOPY breaks other launchers is unproven (BG3 needs it).
- Until 183, hand fix: delete the NOCOPY line in Cyberpunk's settings.
- The auto-fixer still adds NOCOPY for a Cyberpunk config without the v2 pool lines.

## iPad result (Nov 29, 181, hand-removed NOCOPY; iPad driver)
One run: past redprelauncher to the intro video ("PRESS ... TO CONTINUE") at 60 fps, 4874 MB, ~80 s after Play; JIT pool 896 MB. `[child-end] redprelauncher.exe status=0xffffffff lived=2.71s` still logged (launcher exiting after handing off; not a fault). Logs: PC claudepath logs\cp-bo3-2026-11-29\.
Note: the test hook `launch 1091500` reported done but started nothing; launch it by hand until that is looked at.
