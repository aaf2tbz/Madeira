# app-review-bugs-all: the 8 app-review bug fixes in one patch
Base: source/madeira-0.2.180 (patch paths a/app/Madeira/...; `git apply --check` passes from source/madeira-0.2.180/Madeira). From the Nov 28 app review (plans/app-review-2026-11-28, artifact XGpbnAkMpWVYWnX4oEfz7K).
**Status: written, NOT swiftc-checked (no Swift in cloud), NOT built, NOT device-tested. Second review: see REVIEW.md.**

Same changes as copy-settings-real, ipad-this-device-label, signing-expiry-warning, find-on-steam-keep-name, stopped-box-right-game, badge-after-stop, shared-setup-show-all, onboarding-translate, applied in that order. Two overlaps merged by hand: Library.swift (fixes 1 and 4 add helpers at the same spot; both kept) and Localizable.xcstrings (55 new keys; JSON parses, 1157 keys). Use this OR the single patches, not both. Each fix's README has its off switch. Bugs not in here: see NOT-FIXED.md.
