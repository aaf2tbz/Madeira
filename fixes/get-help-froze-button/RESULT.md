# RESULT: get-help-froze-button (stacked on get-help-screens-tidy rev 2)

Checked on the Linux laptop against 0.2.180-og.

## Compile
The branch's get-help-screens-tidy.patch is identical to fix/get-help-screens-tidy's rev 2. Applied tidy, then this patch (patch -p1, no offsets). check-get-help.py passes (with the new froze checks). Localizable.xcstrings is valid JSON. Whole-app Swift typecheck: no new errors (only the existing Squeeze one); GetHelpTarget's new `live` field and the memberwise init call compile.

## Review: PASS
- Adds "Game stuck? Get Help" above Quit game in both in-game Session menus, only when GetHelp.enabled && GetHelp.frozeRow; off: env.MADEIRA_GET_HELP_FROZE_ROW = 0 (catalog entry included).
- The live sheet adds "What the player saw: It froze ..." at the start of the report, hides Play Again (the game still runs) and Done / "no fix" close the sheet instead of relaunching. The other Get Help paths are unchanged (live defaults to false).
- It reads the log while the game runs, which is the useful log for a freeze. Not device-tested (whether the sheet shows over a stuck game and takes the gamepad).
