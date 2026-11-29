# RESULT library-select (laptop, 0.2.180, after stores-desktop-button)

applies (NewLook.swift offset 68)

Typecheck: whole-app swiftc -typecheck (xtool iOS SDK) on 0.2.180 with delphi-x87, unity-vdcfg, quit-force-2, steam-free-popup, stores-desktop-button, library-select applied in that order: only the known baseline error (Squeeze iOS 17.5); no warnings in the patched files.

Review: PASS WITH NOTES
- Delete goes through StorageModel.ask / the Storage remove path, so the same safety applies (program folders through ProgramFolder.url with the other entries' owner paths; Steam only for Madeira-managed libraries).
- Off: env.MADEIRA_LIBRARY_SELECT = 0 or env.MADEIRA_STORAGE_DELETE = 0.
- Note 1: ask() sets model.alsoFiles = true, and alsoFiles is saved to UserDefaults (madeira.storage.alsoFiles). One Library delete turns on Settings > Storage's "Also delete the program's folder" for good. Suggest a local flag for this path, or restore the old value after the confirm.
- Note 2: StorageModel.libraryRow runs for every card on every redraw (the bar, the mark, the tap) with linear store lookups; fine for normal libraries, could stutter with hundreds of games.


## Laptop fix (2026-11-29T05:44Z): library-select.fix2.patch
Apply AFTER library-select.diff (patch -p1 from the Madeira root). Fixes note 1: a Library delete no longer leaves Storage's saved "Also delete the program's folder" on. LibrarySelect keeps the value it had before the Library delete and puts it back when the removal ends (storage.running true -> false, after deleteNow has read it) or when the sheet is cancelled. Same ordering the existing onDismiss already relies on (Delete dismisses, then deleteNow on the next main-queue turn sets running before onDismiss). Typecheck: see below.

Typecheck (2026-11-29T05:50Z): whole app on 0.2.180 with delphi-x87, unity-vdcfg, quit-force-2, the store trio, library-select.fix2, steam-pin-client and dock-client-reseed rev 2: only the Squeeze baseline error.


## Host test follow-ups (2026-11-29T05:56Z, laptop)
The apply-all test showed these tests going stale with this fix (they assert the old text or copy code without the new symbol). Test-only patches, `patch -p1` from the Madeira root, each passes (exit 0) on the apply-all tree: tests-check-new-look.patch. App code unchanged.
Side note: in Select mode a pinch can still mark a game (the pinch guard only covers opening one). Minor.
