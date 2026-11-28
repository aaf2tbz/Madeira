# copy-settings-real: Copy Settings copies the game's real settings
Base: source/madeira-0.2.180 (patch paths a/app/Madeira/...; `git apply --check` passes from source/madeira-0.2.180/Madeira). From the Nov 28 app review (plans/app-review-2026-11-28, artifact XGpbnAkMpWVYWnX4oEfz7K).
File: copy-settings-real.patch. Combined with the other 7: app-review-bugs-all/app-review-bugs-all.patch (same changes, Library.swift and Localizable.xcstrings conflicts already merged).
**Status: written, NOT swiftc-checked (no Swift in cloud), NOT built, NOT device-tested. Second review: see REVIEW.md.**

## What it does
Copy Settings (game page button and controller row) copied `entry.config`, which migrateEntryOptions empties the first time the page opens (Library.swift:2967), so it nearly always copied "# Default configuration". Now it copies a header with the game and build, launch arguments, the switches that are on (AVX, NVIDIA, older NVIDIA, GPU card, Wine C++ runtime, Japanese locale) and the game's own config file (bcd.configText).
## OFF SWITCH
`env.MADEIRA_COPY_SETTINGS_REAL = 0`: the old copy (entry.config or "# Default configuration"). Default on. Add to ConfigCatalog.generated (category "App & front end").
## Files touched / limits
Library.swift only.
## Online: UI-only, no upstream code to port. I did not find how Winlator/GameNative copy settings (unchecked).
