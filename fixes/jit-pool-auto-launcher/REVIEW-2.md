# REVIEW-2 jit-pool-auto-launcher (fresh reviewer, base 0.2.181, no compiler)
Verdict: needs small fix (catalog category); code otherwise compiles by reading.

## Fix needed
- Catalog row: `category: "Memory"` but the neighbouring rows (and 213 others) use `category: "Memory & JIT pool"`. Quote: `title: "Auto bigger pool: no NOCOPY for launcher programs", kind: .bool, defaultValue: "1", category: "Memory",`. This creates a stray one-row category in the settings UI. Change to "Memory & JIT pool".
## Compile check
- Only caller of `JITPoolAuto.apply` is Library.swift:2067; the diff updates it with `program: entry.launchRelativePath` (String, non-optional); the new `program:` has default "" so any other caller still compiles. `missing`/`added` not called elsewhere (grep), defaulted `launcher:` params are safe.
- `values[$0.key] == nil && !(launcher && $0.key == "env.MADEIRA_X64_IMAGE_NOCOPY")` type-checks (tuple labels key/value kept). MadeiraConfig.flag, LogStore.shared.log(level:) exist. programName/isLauncherProgram are static in the enum, called unqualified from static funcs: OK.
## Logic notes
- `name.contains("launcher")` matches the program name, so also EpicGamesLauncher.exe, "Battle.net Launcher.exe", Rockstar Launcher: those entries now get pool-split only (no NOCOPY). Intended per README but broader than the A/B evidence (only Cyberpunk REDprelauncher shown).
- Dock-started Steam entries have launchRelativePath == install folder (Library.swift:678-683, no "game" start), so programName is the folder name; a folder with "launcher" in its name would be misclassified, and real launcher EXEs run by Dock are not caught. Edge case, matches README "Not done".
- The log "is launcher-type" prints before the guard, so it appears even when nothing is added; and when a launcher config already has pool-split, `added` returns nil and the log says "already sets pool-split and MADEIRA_X64_IMAGE_NOCOPY" (misleading: NOCOPY intentionally skipped). Cosmetic. Return false then means no restart prompt, which is right.
- MADEIRA_JIT_POOL_AUTO_LAUNCHER flag defaults on; 0 restores 181 behaviour. Old NOCOPY lines already in configs are untouched.
## Games/paths touched
Only the post-EXHAUSTED auto-writer (Library.swift:2064-2070, LibraryBCD.swift JITPoolAuto). Slay the Spire 2 / Satisfactory (non-launcher) unchanged; Cyberpunk REDprelauncher, GTA V PlayGTAV, anything with "launcher" in the exe name changed.
## Interaction with game-only-probes
Disjoint hunks in LibraryBCD.swift and ConfigCatalog.generated.swift, separate enums, no shared symbols. Compatible.
