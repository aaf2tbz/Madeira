# shared-setup-show-all: Apply Shared Setup shows every change and filters unsafe lines
Base: source/madeira-0.2.180 (patch paths a/app/Madeira/...; `git apply --check` passes from source/madeira-0.2.180/Madeira). From the Nov 28 app review (plans/app-review-2026-11-28, artifact XGpbnAkMpWVYWnX4oEfz7K).
File: shared-setup-show-all.patch. Combined with the other 7: app-review-bugs-all/app-review-bugs-all.patch (same changes, Library.swift and Localizable.xcstrings conflicts already merged).
**Status: written, NOT swiftc-checked (no Swift in cloud), NOT built, NOT device-tested. Second review: see REVIEW.md.**

## What it does
Before, the apply sheet showed counts ("N game settings") with launch arguments hidden inside, and wrote the config as it came. Now: a "Launch arguments" section shows them in full with an orange trust note; "Game settings" and "Launch switches" disclosure groups list every field/switch with its value; Apply writes only "key = value" lines with a plain key (letters, digits, . _ -, max 80; same key rule as SharedConfigs.safe) and a one-line value, keeping comments and blank lines and CRLF-safe, and logs how many lines it left out. No 300-char value cap (review found it would drop Madeira's own 561-char Battle.net env.MADEIRA_CHILD_ARGS line).
## OFF SWITCH
`env.MADEIRA_SHARED_SETUP_SHOW_ALL = 0`: counts only and the config as it came. Default on. Add to ConfigCatalog.generated (category "App & front end").
## Files touched / limits
GameSetupShare.swift, Localizable.xcstrings. "Config lines" still lists every line, including any the filter will drop (follow-up: mark them). Game settings lists all shared fields, so it can be long; it is folded.
## Online: UI-only, no upstream code to port. The filter is our own SharedConfigs.safe. How other launchers preview shared configs: not checked.
