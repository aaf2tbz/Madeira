# get-help-froze-button: "Game stuck? Get Help" in the in-game Session menu

Written Nov 28 2026 (thread "Fix Get Help screen problems"), Cameron: "Yes, we can add that too." Swift only, ours.
**Apply AFTER get-help-screens-tidy** (same files; this patch is a diff on top of it: `patch -p1` at the Madeira root, dry-run clean on tidy-patched 0.2.180). NOT compiled, not device-tested.

## What a player sees
While a game is up and stuck, open the Madeira Session menu (the same one with Quit game). A new button above Quit game says "Game stuck? Get Help / reads the log so far". Tap it: the Get Help sheet opens over the game and reads the log as it is now. The report starts with "What the player saw: It froze (...the log ends where it is now)". The existing upload already waits for a running game (up to 120 s) and marks it still running. The last screen says "Close Get Help to go back to the game. If it is still stuck, tap Quit game in the menu." and has Done (no Play Again, the game is still up).
Same menu code on iPhone and iPad (both the card menu and the tabbed list menu get the row).

## Off switch
`env.MADEIRA_GET_HELP_FROZE_ROW = 0` hides the row. (Get Help off, env.MADEIRA_GET_HELP = 0, hides it too.) Catalog line added by hand; regenerate with gen-config-catalog.py.

## Limits / unchecked
- Madeira's menu must still be reachable while the game is frozen (the floating menu button is Madeira's own UI, not the game's); not tested on a device.
- Reason sent to the server stays "player"; the froze note is in the report text.
- 3 new six-language texts. check-get-help.py: +3 source checks, pass; swiftc parts skipped.
Online: app UI only, no engine/game behaviour; no upstream to compare.
