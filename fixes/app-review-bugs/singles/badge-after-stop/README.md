# badge-after-stop: Game page pill says "Stopped last time" after a crash
Base: source/madeira-0.2.180 (patch paths a/app/Madeira/...; `git apply --check` passes from source/madeira-0.2.180/Madeira). From the Nov 28 app review (plans/app-review-2026-11-28, artifact XGpbnAkMpWVYWnX4oEfz7K).
File: badge-after-stop.patch. Combined with the other 7: app-review-bugs-all/app-review-bugs-all.patch (same changes, Library.swift and Localizable.xcstrings conflicts already merged).
**Status: written, NOT swiftc-checked (no Swift in cloud), NOT built, NOT device-tested. Second review: see REVIEW.md.**

## What it does
The run pill came only from tested results, so right after a crash it still said "Runs well". LogTrail's [game-end] now records per game (by Windows path, UserDefaults madeiraLastRunStopped): stopped by itself -> stored; a clean run (window shown, no bad end, no Wine crash) -> cleared; player quit before a window -> unchanged. The pill shows an orange triangle and "Stopped last time" while stored. Tap still opens Why this rating. Cover marks are unchanged.
## OFF SWITCH
`env.MADEIRA_BADGE_AFTER_STOP = 0`: always the tested rating. Default on. Add to ConfigCatalog.generated (category "App & front end").
## Files touched / limits
RunStatus.swift, LogTrail.swift, Localizable.xcstrings. The pill re-reads UserDefaults when its view redraws (no observer), so it updates when the library/game page comes back.
## Online: UI-only, no upstream code to port. How other launchers show a last-run failure: not checked.
