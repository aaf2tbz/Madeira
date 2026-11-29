# RESULT steam-free-popup (laptop, 0.2.180)

applies (files/ diff, -p1 in app/Madeira)

Typecheck: whole-app swiftc -typecheck (xtool iOS SDK) on 0.2.180 with delphi-x87, unity-vdcfg, quit-force-2, steam-free-popup, stores-desktop-button, library-select applied in that order: only the known baseline error (Squeeze iOS 17.5); no warnings in the patched files.

Review: PASS
- Sheet and the old alert share askingFree through two Bindings gated by Self.freeSheet: only one can show. Default on (MadeiraConfig.flag fallback true); env.MADEIRA_FREE_GAME_SHEET = 0 gives the 0.2.180 alert.
- The 500 ms wait before the result alert is right: an alert raised while a sheet dismisses is dropped by SwiftUI.
- Add is disabled while the trimmed text is empty; onSubmit checks the same.
- Notes: new strings (footer text) need Localizable.xcstrings entries if the app checks that; no ConfigCatalog entry for the new key.
