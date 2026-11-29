# RESULT delphi-x87 (laptop, 0.2.180)

applies (patch -p1 --dry-run clean on app/Madeira/Library.swift)

Typecheck: whole-app swiftc -typecheck (xtool iOS SDK) with the patch: only the known baseline error (ContentView Squeeze iOS 17.5). No new errors or warnings in Library.swift. `try? handle.read(upToCount:)` in the `while ..., let` and `carry + part` compile fine.

Review: PASS
- Helpers match the real code: hostURL (C: only, no ".."), peMachine (0x14c = 32-bit), isBatch, servicesScript, launchWindowsPath; same guard shape as epicParent.
- Precedence checked in WineProcessBridge.m per_launch: FEX_X87REDUCEDPRECISION is listed, so the value set here is kept over madeira.cfg, and the game's own env lines ($MADEIRA_CFG_GAME) still win. Only the Automatic case changes; Reduced/Full unchanged.
- Chunk scan is correct: 10-byte carry covers matches across 4 MB edges; Data(window.suffix(..)) re-bases the slice; stops at 24 MB or EOF; handle closed by defer. Runs on the launch worker, not the main thread.
- Notes (not blockers): (1) a global madeira.cfg env.FEX_X87REDUCEDPRECISION=1 is now overridden for Delphi exes (a per-game line still wins), as REVIEW.md intends. (2) Entries with startServices / a GOG setup batch skip the check (servicesScript guard), so a Delphi game there gets no fix. (3) New key env.MADEIRA_DELPHI_X87 is not in ConfigCatalog.generated.swift; regenerate on the PC/Mac (not on Linux). check-config-catalog already fails on pristine 0.2.180 ("out of date"), so no new failure.
