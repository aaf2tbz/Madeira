# RESULT: steam-install-check (laptop, 2026-11-29T17:43Z; second review, independent)

## Compile: PASS
Applies at fuzz 0 on 0.2.180. Whole-app Swift typecheck (xtool iOS SDK): 0 new errors (only the old Squeeze one).
Checked: SteamInstallFiles.sizeOnDisk exists, MadeiraDock game.library is drive-relative steamapps (same as BatchMove/StorageManager).

## Review: PASS WITH NOTES (no blocker)
1. **Main-thread walk, repeated.** shortfall() runs synchronously in launchLibraryEntry (main actor).
   - It can block the UI for up to 2 s on every Play press.
   - For a big game whose walk passes 2 s or 300,000 entries it returns nil, and installCheckWarned is only set on a warning. So that game pays the stall on EVERY Play and is never checked.
   - Other callers run sizeOnDisk in a detached task (BatchMove.swift:19).
   - Suggest: remember per app run that a game's walk gave up (or was fine), or run the walk off the main actor before Play.
2. **Empty or missing folder never warns.** The `entries > 0` guard means a fully missing common/<installdir> (the worst case) returns nil. If that's deliberate (folder unreadable), say so in the README. Otherwise treat a missing folder with a large record as found = 0.
3. Nit: hunk 1 is inserted between record()'s doc comment ("The `AppState` block of ...") and record(). That comment now sits above InstallShortfall, and record() has none. In ContentView the "Play in the library" doc comment now documents the @State var. Move both insertions one line up.
4. Logical file sizes vs SizeOnDisk: fine for the 70 % / 1 GB threshold.

Off: env.MADEIRA_INSTALL_CHECK = 0 (walk not run). Not run on a device.


## -2 (2026-11-29T21:21Z, laptop; for build 182, base 0.2.181): steam-install-check-2.patch
- The folder walk now runs in Task.detached; Play continues by itself when it finishes. Each game is checked once per app run, whatever the answer. A second Play during the walk is ignored and logged.
- A walk that gives up (2 s / 300,000 entries) is logged as `[install-check] app=N not checked: ...` and is not repeated.
- A missing or empty common/<installdir> now counts as 0 found, so it warns. An unreadable folder gives "not checked".
- The doc comments are on the right declarations.
- Swift typecheck: 0 new errors.
- Independent review: PASS WITH NOTES.
  - The first checked Play logs one extra "did not start" LogRuns entry, because launchLibraryEntry runs twice.
  - Unreadable subfolders and symlinked files can undercount.
  - The 2 s cap is checked between entries.
  - Needs a ConfigCatalog regen (env.MADEIRA_INSTALL_CHECK).
