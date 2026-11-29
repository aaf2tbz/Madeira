# steam-free-popup (base 0.2.180)
Add a Free Game: text-field alert (overflowed on iOS 27 glass) -> Apple form sheet, medium detent, Cancel/Add in the bar, Add disabled while empty. The entry itself already sits on the Steam store page (NewLookStorePage, signed in only); unchanged.
Off switch: env.MADEIRA_FREE_GAME_SHEET = 0 -> old alert, identical to 0.2.180.
Files: files/SteamGames.swift (diff steam-free-popup.diff). Mockup: before-after.png (a mock, not a device shot).
Status: NOT compiled (no Swift here: laptop compile check pending), NOT device-tested.
