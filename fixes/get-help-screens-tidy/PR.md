# get-help-screens-tidy: Get Help screens and the "Stopped" box, cleaned up

Written Nov 28 2026 (thread "Fix Get Help screen problems"), from the coordinator's review of the 45 sweep screenshots
(logs/sweep-0.2.180/get-help-screenshots/). Cameron approved all of it ("Yes, fix them", Nov 28 15:58Z). Ours, Swift only.
Patch against 0.2.180 (`patch -p1` at the Madeira root; dry-run clean on the 0.2.180 files). NOT compiled (no swiftc in the cloud),
not device-tested. Needs: laptop typecheck, laptop second review (REVIEW.md), then the iPad/iPhone look.

## Two off switches (madeira.cfg)
- `env.MADEIRA_STOPPED_SMART = 0`: the "<game> Stopped" offer goes back to the old rule and the old fixed text; no stage move, no stale-offer drop.
- `env.MADEIRA_GET_HELP_TIDY = 0`: every Get Help screen, the start card's failure box and the library alerts show their text exactly as before.
Catalog: both keys were added by hand to ConfigCatalog.generated.swift; run build/tools/gen-config-catalog.py on the PC to regenerate (it could not be run faithfully in the cloud).

## What changes, by the coordinator's list
1. **Stopped box only for a real crash** (stopped-smart). `GetHelpCenter.verdict` (GetHelpView.swift), called from LogTrail.finished, replaces the inline test. Quiet now: a helper program's exit code (installer/prereq/redist names in the exit text) while the game window showed; a game that showed its window, ran 2 min or more and left with a plain exit code; an installer-like title (install/setup/redist) that left without a window and without a Windows error. A Windows error or a Wine crash always counts. Each skip logs `[get-help] stopped-smart: no offer (...)`. Evidence the old rule over-fired: logs show 6 offers for "Raft ... 0xC0000005" (real), but also "Little Nightmares ... exit code 1627/1602/9002 (ue4prereqsetup_x64.exe)" and "InstallAntiCheat ... exit code 1" (not game crashes).
   The alert text now says the cause in plain words ("X crashed before its window appeared.", "X closed with an error.", "Madeira closed while X was running: the app crashed or iOS ended it to free memory."), and the sheet shows the same sentence on top.
2. **Right game** (stopped-smart). (a) A "Stopped" offer for an earlier game is dropped when another game starts (LogTrail.play/began -> GetHelpCenter.sessionStarted) and not raised while another game runs. (b) The offer sets `GetHelpCenter.focus`; both library pages (FluxLook, RunStatus grid) put that game on the stage behind the box once (and RunStatus clears a store filter that hid it).
3. **Cut-off text** (get-help-tidy). The "Not what you saw?" choices wrap (LazyVGrid) instead of scrolling off the edge; 12 pt spare under the step text; the lone last screen no longer says "Step 1 of 1 / Close Get Help and tap Play again" over a Play Again button: no step label, "Tap Play Again to try the game again."
4. **Mixed messages** (get-help-tidy). When the answer says there is no fix yet (phrase list in `isNoFix`: "no fix", "cause is not known", "don't have a fix" ...) and has nothing to apply, the steps show once on a "No fix yet" screen as "You can still try" bullets, with Play Again and Discord, no numbered steps. This is a client-side heuristic; the real wording fix is in the Get Help server (message sent to that thread).
5. **Jargon** (get-help-tidy). `PlainWords.plain` swaps program/DLL names, "JIT memory/pool", "Madeira Dock", Windows error hex codes and "Export the (diagnostic) log" in the answer card, the sheet's red line, the start card's failure box and the library alert text; the original shows under a collapsed "Details" when it changed. The start card's heading "Madeira Dock stopped" is now "The game launcher stopped".
6. **One message set / alert titles**. The offer alert, the sheet's top line and the log use the same sentence. The library alert is titled with the game's name when its text names the game, else "Madeira" (was "Library").
7. **Small**: Get Help is the bold default button in the Stopped alert; the loading sheet has one Cancel (toolbar), not Close plus Cancel; the first-screen "Sent to the Madeira team" line stays, the duplicate "The team already has your logs" footnote on the last screen is gone; the game page's Get Help caption is darker.

## Not done / limits
- The Stopped box body is a system alert: its grey text is Apple's, not changed (the new text is shorter and carries the cause).
- Server-side answer wording is not changed here (see Get Help thread).
- 12 new texts have six-language entries (Localizable.xcstrings, appended at the end; Xcode will re-sort).
- check-get-help.py updated (one literal moved) + 7 new source checks: all pass; swiftc parts SKIP (no swiftc).

Online: this is app wording/UI only (no game, engine or Wine behaviour), so there is no upstream project to compare; nothing found to check.
Fix marker: src:app/Madeira/GetHelpView.swift | static func verdict(reason: String?, code: String, why: String, windowShown: Bool

## Added Nov 28 (Cameron: "Yeah, let's do that"): more "Not what you saw?" choices
Before: It froze, It crashed, Black screen, Stuck loading, Graphics look wrong, Low FPS, Controls don't work, No sound (8). With get-help-tidy on (`sawChoices` in GetHelpView.swift): It froze, Stuck loading, Black screen, It crashed, Controls don't work, No sound or bad sound, Very slow or choppy (was Low FPS), Graphics look wrong, **Won't download or install** (new), **Steam or sign-in problem** (new). Off = the old 8. They wrap. The server gets "What the player saw: <choice>" as free text, so no server category change is needed, but the Get Help server thread should know the two new phrases. 7 new six-language texts.
"Froze" live log: NOT done. Get Help is opened from the library or game page, and the app cannot show it over a frozen game; the log it reads is the game's last run. Capturing while still stuck would need a trigger inside the game session (separate change; say if wanted).
