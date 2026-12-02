# REVIEW graphics-presets-1
Plan: plans/graphics-presets-2026-12-01.md. Files: GraphicsPresets.swift (new, add to the Xcode target) + graphics-presets-1.patch (Library.swift against 0.2.181; rebase onto 184 (build thread: 184 source is not in project files, only 0.2.181; hunks touch 3 spots in Library.swift)).

## What it does
- Game details > Display > Graphics picker (Game's own / Recommended / Faster), only for games in `GraphicsPresets.presets` (Elden Ring, Steam 1245620, first). Default = Game's own (nil): nothing changes unless the player picks.
- A tier sets entry.metalFXUpscale / frameGeneration (the preset owns both, so the game's and Madeira's frame generation cannot both be on) and writes only the listed keys in the game's own settings file, with a one-time `.madeira-orig` backup. "Game's own" restores the backup byte for byte.
- At launch (applyEnvironment) the chosen tier's keys are written again, and the game's settings files are listed in the log as `[preset-dump] file (N settings): section/key=value ...`. That log line is how we learn Elden Ring's real keys: NO file edits are shipped for it yet, so a tier is Madeira-side only (Faster = MetalFX 1.5).
- Off switch: `env.MADEIRA_GRAPHICS_PRESETS = 0` hides the picker, writes nothing, dumps nothing.
- Reuses IniDocument / IniFileText (byte-preserving, UTF-16 safe), GameIniFiles.isSettingsFile, GameConfigFolders. Edit paths: no "..", no leading "/", settings-file types only, one-line values.

## Known gaps (honest)
- NOT COMPILED: no Swift here. Laptop owes a compile check; the `&entry` inside the Binding setter in the picker is the likeliest compile problem (fallback: do the apply in .onChange).
- Elden Ring file keys unknown (unproven). Need one iPad launch with the picker set, read `[preset-dump]` from the log, then add Edits for Recommended/Faster and re-review.
- Does not run anything on the iPad yet. Not tested.
- XML files never get new keys (IniDocument.add skips XML), so an XML preset must name keys that already exist.
- Default is Game's own, not Recommended (plan said Recommended): safer until a tier is proven on the iPad.

## Retest list (shared fix groups): any game later given a preset; Elden Ring only for now.
## Review: per rule 0f (coordinator, Dec 2) no second review; compile check by the build thread (PC xtool or laptop) + the off switch. Compile check: OWED.
