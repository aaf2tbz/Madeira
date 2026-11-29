# quit-force (BD2 "Quit game" leaves Wine running)
Online: nothing found for this exact case (searched Unity/Wine Alt+F4 / WM_CLOSE ignored; only generic Wine "refuses to quit" bugs, e.g. https://www.winehq.org/pipermail/wine-bugs/2020-May/535161.html, https://bugs.launchpad.net/bugs/1297150).
Evidence (after-kill-last-game-log, BD2, Nov 29): 20:13:32 "Quit game: back to the library"; "graceful close requested" (Alt+F4 posted); 20:13:42 "closing the desktop behind the library (10 s after Quit)"; game keeps rendering; 20:15:03 "[game-end] ... Wine still running 90 s after the library came back".
Code: Library.swift quitToLibrary only posts Alt+F4 and closes the desktop; nothing ends the program. Wine runs inside the app (no child to kill). The only exit was the force-close menu item, which the library screen hides after Quit.
Cause why the game ignored Alt+F4: UNPROVEN (maybe an in-game "quit?" box now hidden behind the library, or Unity ignores the synthetic key).
Fix: 30 s after Quit game, if Wine still runs (not Dock/Steam), log "[quit-force]" and exit(0): same as the manual Close Madeira. Off: env.MADEIRA_QUIT_FORCE_EXIT = 0 (madeira.cfg or the game's config).
Trade-off: the app closes; Madeira must be reopened (a second game needs that anyway).
Status (v2): off switch now reads the game's own config first (MadeiraConfig.gameValue), then madeira.cfg, per laptop review. Use quit-force-2.patch. Laptop typecheck + review done on v1 (only that one fix). Device test still needed (BD2).
