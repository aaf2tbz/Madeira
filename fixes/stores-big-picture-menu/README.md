# stores-big-picture-menu (rebased on source/madeira-0.2.181, applies to 181 NewLook.swift + Library.swift)
Bug (Cameron, 0.2.181): the Stores tab has no Accounts button (stores-desktop-button shipped), so the Steam Big Picture row (steam-big-picture patch, lived on the Accounts page under Windows Desktop) has no entry point.
Fix: the Windows Desktop toolbar button becomes a menu (Windows Desktop, Steam Big Picture) when Settings > Appearance > Steam Big Picture is on and LibraryEntry.steamClientInstalled. Otherwise it stays a plain button.
Uses symbols already in 181: LibraryEntry.bigPictureKey, steamClientInstalled, bigPictureTarget(in:).
Off: turn Settings > Appearance > Steam Big Picture off (the menu goes away, plain button). No new env switch needed: the existing setting is the switch.
NOT compiled, NOT device-tested. Also check: row ids sl-desktop for the controller (A opens the desktop; Big Picture by touch only).
