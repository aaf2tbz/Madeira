# RESULT: steam-big-picture

**CONCERNS / NEEDS-MAC, NEEDS-DEVICE**

Checked 2026-11-27 on Linux against the 0.2.180-og source zip.

## What was run
Patch applies to the 0.2.180-og tree (git apply). Swift NOT typechecked or compiled (no Xcode here).

## Findings
- Should typecheck by eye.
- Defaults to ON although the code calls the feature unfinished (renderer hang in 3 of 4 starts). Default it to off until device tested.
- `bigPictureShown` is an unobserved UserDefaults read, so views can stay stale after toggling.

## Swift typecheck added (2026-11-27)
Earlier lines saying Swift was not typechecked are now out of date.
- Linux, Swift 6.4.3 + iOS SDK, target arm64-apple-ios17.0, all app Swift files with this fix applied: no new errors.
- The one error is also in the unpatched app: ContentView.swift:1046, Squeeze needs iOS 17.5.
- Typecheck only: not linked, no IPA, not run on a device. All .swift files on disk were checked, so a file missing from project.pbxproj would NOT show up here.

## Re-check 2026-11-28T18:58Z: regenerated patch (8d763fc)
## Compile: PASS. Host test: FAIL (test not updated)
- Applies cleanly to 0.2.180 (FluxScreens, Library, NewLook, SettingsPages). Whole-app swiftc typecheck: only the old Squeeze iOS 17.5 error.
- tests/host/check-game-recommendations.py now FAILS: lines 172-180 assert the OLD compile-time switch (`#if MADEIRA_BIG_PICTURE_UI ... static let bigPictureShown = false`) and "no runtime switch brings it back". The patch replaces that with a UserDefaults toggle (bigPictureKey "bigPictureShown", default false, Settings > Appearance > "Steam Big Picture"). Update the test with the patch (assert the default is off and the toggle exists).
## Review: PASS WITH NOTE
Default off, one toggle, read through @AppStorage in the 3 views; LibraryEntry.bigPictureShown reads the same key. Only the stale test above.


## Host test follow-up (2026-11-29T06:23Z, laptop)
tests-check-game-recommendations.patch (test-only, patch -p1 from the root): lines 172-180 asserted the old MADEIRA_BIG_PICTURE_UI compile flag; now they check the one UserDefaults toggle (off by default) that hides the card. Exit 0 on the final apply-all tree. Apply after this fix and before game-lists-merged (it applies on top).
