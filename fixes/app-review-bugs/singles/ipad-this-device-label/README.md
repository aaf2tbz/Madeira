# ipad-this-device-label: iPad says "This iPad" instead of "This iPhone"
Base: source/madeira-0.2.180 (patch paths a/app/Madeira/...; `git apply --check` passes from source/madeira-0.2.180/Madeira). From the Nov 28 app review (plans/app-review-2026-11-28, artifact XGpbnAkMpWVYWnX4oEfz7K).
File: ipad-this-device-label.patch. Combined with the other 7: app-review-bugs-all/app-review-bugs-all.patch (same changes, Library.swift and Localizable.xcstrings conflicts already merged).
**Status: written, NOT swiftc-checked (no Swift in cloud), NOT built, NOT device-tested. Second review: see REVIEW.md.**

## What it does
Install-place pickers (Steam and non-Steam), Installed on, batch move and the Steam drive-missing error said "This iPhone" on iPad. New `ExternalDrives.thisDevice` (utsname model prefix "iPad", so it works off the main actor, as CompatReport.device already does) replaces every literal, including the two comparisons in BatchMove (same value both sides, set once per launch, so they stay consistent). Steam download note says "this device". Adds "This iPad" (6 languages) and a format string for the drive-missing error.
## OFF SWITCH
`env.MADEIRA_THIS_DEVICE_NAME = 0`: "This iPhone" everywhere, as before. Default on. Add to ConfigCatalog.generated (category "App & front end").
## Files touched / limits
ExternalDrives.swift, BatchMove.swift, SteamGames.swift, SteamOwnedLibrary.swift, Localizable.xcstrings. Edge: a drive the player named exactly "This iPad" would now compare equal to the device on iPad (before, the same was true for "This iPhone").
## Online: UI-only, no upstream code to port. utsname machine ids (iPad16,9, iPhone17,1) are what CompatReport.device already logs.
