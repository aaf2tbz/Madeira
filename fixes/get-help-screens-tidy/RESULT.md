# RESULT: get-help-screens-tidy

Checked on the Linux laptop against 0.2.180-og.

## Compile
Applies with `patch -p1` at the tree root. Swift typecheck of the whole app (all files, not only the 6): no new errors (only the existing Squeeze one). check-get-help.py: passes before and after. Every other tests/host script that names LogTrail, GetHelpView, RunStatus or FluxLook gives the same result before and after.

## Overlap
Applied before and after remote-run-status, wcp-import (both diffs), steam-layout-import, steam-big-picture, library-scroll-shadow, storage-files-link and editor-plain-labels: no rejects either way, only line offsets (Library.swift up to 33 lines, RunStatus.swift 6).

## Review: PASS WITH NOTES (look at the 120 s rule)
- Off switches work as described: with MADEIRA_STOPPED_SMART = 0, GetHelpCenter.verdict returns exactly the old rule (reason nil and Windows error / non-zero exit code / no window) and no new text; sessionStarted and the focus changes are skipped too. MADEIRA_GET_HELP_TIDY = 0 restores the screen text.
- LogTrail.finished now uses verdict.crashed for both the "Stopped" offer and stoppedByItself, so everything that reads stoppedByItself (the fix-check "ended" note, AutoTune's .crashed vs .played, AutoTest) follows the new rule. With the switch on, these are no longer "crashed":
  1. no Windows error and no Wine crash, window shown, and 120 s or more of running: any non-zero exit code after 2 minutes counts as the game's own exit. A game that crashes with plain exit code 1 after playing a while (no Windows error recorded) now gets no Get Help offer and AutoTune would call it played. Consider keeping it "crashed" for a non-zero code, or raising the time, or excluding codes known as crash codes.
  2. a helper program's non-zero exit with a window shown (matched by words like setup, install, redist, crashreport in the exit text from gameChildEnd); "install" and "setup" are broad.
  3. an installer-like library title with no window.
- verdict is nonisolated and reads GetHelp.stoppedSmart (a static let): fine in Swift 5 mode.
- Localizable.xcstrings gains the new strings; not checked for other languages.
- Not device-tested.

## Rev 2 (head 5ce6598) re-check
- Applies with `patch -p1`; check-get-help.py passes; Localizable.xcstrings is valid JSON; whole-app Swift typecheck (with froze-button on top) has no new errors.
- Rev 2 only adds the longer "what happened" choice list (behind PlainWords.on, otherwise the old 8) and its translations.
- Review unchanged: PASS WITH NOTES (the 120 s own-exit rule above still applies).


## Host test follow-ups (2026-11-29T05:56Z, laptop)
The apply-all test showed these tests going stale with this fix (they assert the old text or copy code without the new symbol). Test-only patches, `patch -p1` from the Madeira root, each passes (exit 0) on the apply-all tree: tests-check-jit-method.patch. App code unchanged.



## Host test follow-up (2026-11-29T06:23Z, laptop)
tests-check-dock-start-screen.patch (test-only, patch -p1 from the root): the Dock-stopped label is now PlainWords ("The game launcher stopped", old text with MADEIRA_GET_HELP_TIDY = 0); the test accepts both. Exit 0 on the final apply-all tree. Apply after this fix and before game-lists-merged (it applies on top).
