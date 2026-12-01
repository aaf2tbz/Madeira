# REVIEW-2 game-only-probes (fresh reviewer, base 0.2.181, no compiler)
Verdict: OK (compile-clean by reading; two minor notes).

## Compile check
- LibraryEntry fields all exist: title, relativePath (Library.swift:272-276), steamID Int? (:284), steamAppID Int? (:395), desktop Bool? (:337), launchRelativePath String (:678). `entry.steamAppID ?? entry.steamID` is Int?, `if let id =` is fine.
- `MadeiraConfig.flag(_:fallback:)` exists (MadeiraConfig.swift:237), reads env.NAME from madeira.cfg then getenv. `LogStore.shared.log(_:level:)` exists (LogStore.swift:214).
- ContentView call sites: `profile` is `LibraryEntry` inside `if let profile`, and `nil` literal in else; `apply(_ entry: LibraryEntry?)` accepts both. @discardableResult covers unused result.
- `private static var exportedOff` is mutable static state; only a problem under Swift 6 strict concurrency (other static vars exist in the app, e.g. GamepadInput.nintendoByCategory). Called only from the launch worker.
## Env override (WineProcessBridge.m)
- No app code sets these 5 names (grep: only ConfigCatalog mentions them), so nothing reads them before GameOnlyProbes.apply.
- apply() runs in runWineFullSequence's global-queue block (ContentView ~3121), before the bridge exports. Bridge madeira.cfg loop `setenv(k, v, 1)` (WineProcessBridge.m:2543) and game-config loop `setenv(...,1)` (:2568) both overwrite. Probe keys are not in `per_launch[]` (:2510-2521, the only "keep game's setenv" list) and not in MADEIRA_ENV_LOCKED, so `env.MADEIRA_TLS_PROBE = 1` still wins over our "0". Confirmed.
- apply(nil) path also unsets prior keys, so one game's 0 does not leak. Dock starts reach runWineFullSequence(profile:) (ContentView:4200, 3010) so they are covered.
## What could break / paths touched
- Games: every library entry except Overwatch/Battle.net, Batman AA, Raft, Halo MCC get 4-5 probes off (log-only). Desktop, entries with no app id whose program is steam.exe/epic/GOG/EA/Ubisoft: unchanged.
- Owner match is loose: any title/path containing "overwatch", "battle.net", "arkham asylum", "master chief" keeps probe on (so every game started through battle.net.exe keeps Overwatch probes on; harmless, same as 181).
- Raft match: title == "raft" or steam id 648800 or program raft.exe. Dock entry's programName is the folder name, so folder "Raft" also matches. A renamed title and no steam id falls to "off" (probe lost, no crash).
- Risk is diagnostics only: a user who needs a probe elsewhere must set the cfg line (documented).
- Cosmetic: patch adds a stray blank line after the MADEIRA_GAME_ONLY_PROBES catalog row (`+` empty line), harmless in Swift array literal.
## Interaction with jit-pool-auto-launcher
Both edit LibraryBCD.swift (hunks at 300 vs 356) and ConfigCatalog (256 vs 678): disjoint, only line offsets (fuzz). Both declare a `programName` helper but in different enums (GameOnlyProbes, JITPoolAuto): no clash. Apply either order.
