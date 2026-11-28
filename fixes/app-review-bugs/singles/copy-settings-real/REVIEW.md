# Review: copy-settings-real (second reviewer, by reading; no Swift compiler)

## Verdict
OK with nits.

## Files touched
Library.swift only: new `private var copiedSettings: String` in LibraryDetail (inserted at old line 3688, after the `libraryPage`/section var that ends with `if let error {...}`, before `iniGameFolder`); the two Copy Settings closures (old 3820-3827) now call it.

## Compile risks
None found.
- `entry.title`, `entry.arguments` (String, Library.swift:285), `entry.config` (String?, :449), `BuildStamp.text` (static String, :137), `bcd.avx/nvidia/olderNvidia/wineVCRT/japanese` (Bool), `bcd.gpuCard`, `bcd.configText` (String) all exist (BCDGameValues, Library.swift:3935-3938). `MadeiraConfig.flag` is nonisolated static (MadeiraConfig.swift:236).
- Property is inside the same struct as `iniGameFolder`, so `entry`/`bcd` (@State) are in scope. `guard ... else { return }` inside a computed property with explicit return: fine.
- `Button("Copy Settings", systemImage:) { ... }` followed by `.padRow("ga-copy-settings") { ... }` on the next line: a trailing-closure Button then a modifier is fine (same shape as the neighbouring Share Setup row).

## Behaviour check
Matches README. Flag on: header line with title and build, optional launch args, optional "Switches on", then the game's own config text, else "# No config lines of its own"; ends with "\n". Flag off: byte-for-byte the old expression (`entry.config ?? ""`, "# Default configuration"), now through one helper for both buttons, so both paths stay identical.
- Output is valid madeira.cfg syntax (all extra lines start with `#`), so pasting it into "This game's config" is harmless; the switches are comments and are not re-applied on paste (README does not claim they are).
- "Paste from Clipboard" under Apply Shared Setup expects "madeira-setup:1:..." (GameSetupShare.swift:39); neither old nor new output works there. No change.

## Other games/screens affected
Only the clipboard text from this one button/row, for every game (Steam, GOG, hand-added, Desktop entry: the row is shown for every entry). No stored state, no launch path touched.

## Invariants
- Off switch (`env.MADEIRA_COPY_SETTINGS_REAL = 0`) must give the old text exactly.
- `bcd` must be loaded: it is filled in `.onAppear` (Library.swift:3860-3862 `migrateEntryOptions(); prepareRecommendation(); reloadBCD()`), and the Advanced page cannot be reached before that, so the copy reads current values. The config editor writes through to GameProfile and `bcd.configText` (Library.swift:2932-2944, 3223), so what is copied is what the editor shows.
- Nothing in the copy may include secrets (title, build, args, switches, config only).

## Golden checks to do on device
1. Fresh game, nothing changed: copy, paste in Notes: header plus "# No config lines of its own".
2. Turn on AVX and a GPU card, add `fence-chain = 6` in This game's config, add a launch argument: copy shows all of them.
3. Open a game that still had a legacy `entry.config` (older library file): after opening the page the config text is the migrated lines (was "# Default configuration" before).
4. Same on the controller row (padRow) with a gamepad: same text.
5. Set env.MADEIRA_COPY_SETTINGS_REAL = 0 in madeira.cfg, relaunch: old text.

## Findings
1. (nit) `bcd.nvidia`/`bcd.olderNvidia` are listed even when a GPU card is chosen; the UI disables and ignores them then (Library.swift:3523, 3533; LibraryBCD.swift:98 uses `card == nil && nvidia`). The copy can say "Report an NVIDIA GPU" while the real launch uses the card. Suggest `if bcd.gpuCard.isEmpty` (or `GPUCards.card(bcd.gpuCard) == nil`) around those two.
2. (nit) For a Steam game the launch arguments the player sets on the Steam page may live in `steamProgramArguments`, not `entry.arguments`; only `entry.arguments` is copied. Not wrong, just possibly incomplete.
3. (nit) Strings are English and not through L(): fine for a clipboard text meant for Discord.
4. README says add the flag to ConfigCatalog.generated: not in this patch (documented as a to-do). Confirm it gets added or the switch is invisible in the Settings catalogue.

## Author follow-up (Nov 28)
- Fixed: NVIDIA and older-NVIDIA are listed only when no graphics card is chosen. Patch regenerated, still applies.
- Left as is: steamProgramArguments not copied (Steam program choice is device-specific); catalog entry is for the build thread.
