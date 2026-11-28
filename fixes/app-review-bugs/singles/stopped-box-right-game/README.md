# stopped-box-right-game: The "<game> Stopped" box: right game, no installers, right words
Base: source/madeira-0.2.180 (patch paths a/app/Madeira/...; `git apply --check` passes from source/madeira-0.2.180/Madeira). From the Nov 28 app review (plans/app-review-2026-11-28, artifact XGpbnAkMpWVYWnX4oEfz7K).
File: stopped-box-right-game.patch. Combined with the other 7: app-review-bugs-all/app-review-bugs-all.patch (same changes, Library.swift and Localizable.xcstrings conflicts already merged).
**Status: written, NOT swiftc-checked (no Swift in cloud), NOT built, NOT device-tested. Second review: see REVIEW.md.**

## What it does
(1) An offer still waiting from an earlier run is dropped when the next game starts (LogTrail.play and a fresh LogTrail.began call GetHelpCenter.gameStarting), so it can no longer pop up later over another game (CS2 box over Overwatch Launcher). (2) No offer when the program's file name says setup/install/unins/redist/dxsetup (vortex-setup). (3) When no window ever showed, the text says "It stopped before its window opened." instead of "It closed unexpectedly." (one Text with L(), since an alert message shows a single Text). Each skip/drop is logged with [get-help] offer:.
## OFF SWITCH
`env.MADEIRA_STOPPED_OFFER_CHECKS = 0`: all three go back to before. Default on. Add to ConfigCatalog.generated (category "App & front end").
## Files touched / limits
GetHelpView.swift, LogTrail.swift, Localizable.xcstrings. Unproven: that stale offers caused every wrong-game screenshot; the screenshots fit it but no log line was found that proves the order. Fix-check, works-now and get-help-auto (open/startOpen) are untouched.
## Online: UI-only. Apple: an alert's message takes a Text view (https://developer.apple.com/documentation/swiftui/view/alert(_:ispresented:actions:)-2gsoj.md).
