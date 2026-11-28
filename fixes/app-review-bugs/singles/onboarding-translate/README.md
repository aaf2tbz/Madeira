# onboarding-translate: First-run setup, update line and JIT errors translated
Base: source/madeira-0.2.180 (patch paths a/app/Madeira/...; `git apply --check` passes from source/madeira-0.2.180/Madeira). From the Nov 28 app review (plans/app-review-2026-11-28, artifact XGpbnAkMpWVYWnX4oEfz7K).
File: onboarding-translate.patch. Combined with the other 7: app-review-bugs-all/app-review-bugs-all.patch (same changes, Library.swift and Localizable.xcstrings conflicts already merged).
**Status: written, NOT swiftc-checked (no Swift in cloud), NOT built, NOT device-tested. Second review: see REVIEW.md.**

## What it does
Onboarding's header/primary/secondary helpers take a String, which SwiftUI shows verbatim, and their 25 strings were missing from the catalog. The helpers now look up L(title); "Pair on this %@" is a format string. Adds 43 catalog entries in de/es/ko/pt-BR/ru/zh-Hans: the 26 helper strings, 6 onboarding body texts, 5 VersionLine texts plus "Update available: %@ (build %@)", 5 JITSetup texts.
## OFF SWITCH
`env.MADEIRA_ONBOARDING_TRANSLATE = 0`: helper titles shown as written (catalog entries stay; they only add translations). Default on. Add to ConfigCatalog.generated (category "App & front end").
## Files touched / limits
Onboarding.swift, Localizable.xcstrings. Left out: the long Steam settings paragraph and other interpolated texts ("Step %@ of %@", "Signed in as"...), which need format strings in code. Translations are mine, not a native speaker's; worth a Discord check.
## Online: Apple: Text(String) is not localized, Text(LocalizedStringKey) is (https://developer.apple.com/documentation/swiftui/text). No upstream code.
