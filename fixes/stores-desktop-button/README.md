# stores-desktop-button (base 0.2.180; apply AFTER steam-free-popup because it uses FreeGameSheet) - NewLook.swift, Library.swift
Cameron Nov 28: the per-store pages (Accounts button) go. Stores tab bar: Accounts -> Windows Desktop button (desktopcomputer). Steam signed in: a + menu with Add a Free Game (Apple form sheet) and Steam Workshop. Sign-in/out is already in Settings (Steam and Dock, GOG, itch, Epic, EA). Not installed = already in the Store list. Select Installed Games = Settings > Storage > Select (multi-delete for all stores, StorageManager.swift). A store needing sign-in gets an orange footnote line in the list.
Add a Game File = already the + in the Library tab.
Change Icon: moved to Settings > Store Icons (a row per store; Photos, Files, Reset) when the switch is on. Cost: only the per-store Select button is gone (Settings > Storage has Select).
Off: env.MADEIRA_STORES_DESKTOP_BUTTON = 0 -> Accounts button and store pages exactly as 0.2.180.
Supersedes desktop-to-settings and store-installed-fold (both marked DROPPED).
NOT compiled (laptop), NOT device-tested.
