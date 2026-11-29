# REVIEW steam-install-check (author notes; SECOND REVIEW STILL OWED, needs a fresh reviewer)

Author checked: patch applies clean (`patch -p1 --dry-run`, 0.2.180 source). Threshold logic run on Fallout 4's real numbers (record 100,911,265,352 vs folder 62.67 GB: 62 % and 38 GB missing -> warns).
Not compiled. Things the reviewer must check by reading:
- [ ] `@State private var installCheckWarned` placement in ContentView (struct at line 1514) and that `launchLibraryEntry` (non-mutating) may insert into it (State's setter is nonmutating).
- [ ] `String(format:)` and `Date`/`FileManager.enumerator` need only Foundation (check-steam-library.py compiles SteamInstall.swift as-is).
- [ ] `game.installDir` / `game.library` exist on DockGame (yes: MadeiraDock.swift:33).
- [ ] Walk runs on the main thread, up to 2 s on a huge folder; acceptable? (alternative: detached Task, more code).
- [ ] False positives: games whose SizeOnDisk counts depots Madeira skipped, or Valve-client records that include other apps' shared depots (SharedDepots); threshold 70 % + 1 GB chosen to avoid them; confirm with the golden Steam games (Fallout NV, DRG, Stardew, BG3).
- [ ] `library.error` shows a blocking message; confirm the wording fits the UI and a second Play starts the game.
Golden games to run: Fallout NV, DRG, Stardew Valley, BG3 (large), one 32-bit game: no message expected.
Related: Get Help page get-help-server/ideas/missing-base-files-fallout4.md.
