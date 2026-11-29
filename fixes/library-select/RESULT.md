# RESULT library-select (laptop, 0.2.180, after stores-desktop-button)

applies (NewLook.swift offset 68)

Typecheck: whole-app swiftc -typecheck (xtool iOS SDK) on 0.2.180 with delphi-x87, unity-vdcfg, quit-force-2, steam-free-popup, stores-desktop-button, library-select applied in that order: only the known baseline error (Squeeze iOS 17.5); no warnings in the patched files.

Review: PASS WITH NOTES
- Delete goes through StorageModel.ask / the Storage remove path, so the same safety applies (program folders through ProgramFolder.url with the other entries' owner paths; Steam only for Madeira-managed libraries).
- Off: env.MADEIRA_LIBRARY_SELECT = 0 or env.MADEIRA_STORAGE_DELETE = 0.
- Note 1: ask() sets model.alsoFiles = true, and alsoFiles is saved to UserDefaults (madeira.storage.alsoFiles). One Library delete turns on Settings > Storage's "Also delete the program's folder" for good. Suggest a local flag for this path, or restore the old value after the confirm.
- Note 2: StorageModel.libraryRow runs for every card on every redraw (the bar, the mark, the tap) with linear store lookups; fine for normal libraries, could stutter with hundreds of games.
