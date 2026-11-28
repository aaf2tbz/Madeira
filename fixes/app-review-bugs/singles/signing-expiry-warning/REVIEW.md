# Review: signing-expiry-warning (second reviewer, read-only, no compiler)

## Verdict
OK with nits.

## Files touched
SigningRefresh.swift (SigningRefresh class, new flag, `.reminder`, `warnIfDue()`, `expiryText`, SigningRefreshOffer), NewLook.swift:1976 (Settings status Section), Localizable.xcstrings (5 new keys; "Signing" already exists at line 22484).
The hunk header says `struct DeveloperPortal`, but lines ~497 are in `@MainActor final class SigningRefresh` (SigningRefresh.swift:~493). That is only git's heading guess.

## Compile risks
- `nonisolated static var warningEnabled` mirrors `enabled` (SigningRefresh.swift:497) and `MadeiraConfig.flag` is not actor-bound. OK.
- `warnIfDue()` and `expiryText` are on a @MainActor class and are called from `body`/`onAppear`/`onReceive` closures (MainActor). OK. `update()` is private, called inside the class. OK. `daysLeft`, `signingIn`, `offeredKey`, `offerDays`, `OnboardingModel.shared.presented` all exist (same as `offerIfDue`, SigningRefresh.swift:~620).
- `expiryText` switch: `case nil`, `case 0`, `case 1`, `case let days?` on `Int?` is exhaustive. OK. `String(format: L("Expires in %@ days"), String(days))` is fine.
- `if signing.prompt == .reminder` works because `Prompt` is Equatable (the code already does `== .expiring`).
- Alert actions: the `if signing.prompt == .reminder { /* comment only */ } else if ...` has an empty branch inside a ViewBuilder. This compiles (empty block becomes `buildBlock()` = EmptyView). Low risk. If swiftc complains, put `EmptyView()` in it.
- NewLook.swift:1979 `if SigningRefresh.warningEnabled, SigningRefresh.shared.weekly { LabeledContent(...) }` is fine inside a Section ViewBuilder (view body is MainActor).
- Alert title (`title`, SigningRefresh.swift:~839) falls to "Madeira's signing \(summary)". For `.reminder` that is correct ("Madeira's signing expires tomorrow"), but it is an English-only interpolated String (was already so).

## Behaviour check
- Matches the README. With `MADEIRA_SIGNING_REFRESH` off (default) both entry points call `warnIfDue()`. It needs a weekly profile whose `expires` is still in the future (`update()`), `days <= 2`, no other prompt, no sign-in sheet, onboarding not showing, once per day via the shared `offeredKey`. The alert has only OK because `Button(prompt == .expiring ? "Later" : "OK")` gives "OK" for `.reminder`, and the new first branch hides Sign In / LocalDevVPN / Refresh Now. Good.
- Off switch: `MADEIRA_SIGNING_WARNING=0` makes `warnIfDue` return at once and hides the row. With the flag off and REFRESH off, the code is the old code except that `signing.warnIfDue` is not called. Complete. With REFRESH=1, the `.onAppear` takes the old branch and `warnIfDue` is never reached (and it also guards `!Self.enabled`). Old behaviour is exact.
- The Settings row reads `expiryText` when the Settings list renders. `SigningRefresh.shared` is not observed there, so the row is only as fresh as the last `update()` (init, or `warnIfDue` on library appear/active). Fine, it is day-granular. If a copy has `weekly` true but the date has passed, the row reads "Doesn't expire soon" (README admits this). That wording is slightly misleading for a copy that is expired-but-running; nit.
- Message text says "before then", which reads right under the title "...expires tomorrow/today".

## Other games/screens affected
No games. The alert sits in the library's `SigningRefreshOffer` modifier (Library.swift:2770), on the tab view, next to `model.error`'s alert (Library.swift:2762). Settings status Section gains a row (NewLookSettingsList). SettingsPages.swift:118 still hides the old "Signing" page when refresh is off, so the new row is the only signing UI.

## Invariants
- Never signs in, never calls Apple, never sets `.expiring`/`.failed` while REFRESH is off.
- Once a day at most (key `madeiraSigningRefreshOffered`, shared with the old offer; day = UTC day number, as the old code).
- `.reminder` must never show Sign In / Refresh Now / LocalDevVPN buttons.
- REFRESH=1 path unchanged.

## Golden checks to do on device
1. SideStore/AltStore (weekly) copy with 1 day left: launch, expect one alert "Madeira's signing expires tomorrow" with OK only; relaunch same day: no alert; next day: alert again.
2. Same with 5 days left: no alert, Settings row "Expires in 5 days".
3. Developer-signed (paid/iPad test ID) copy: no row, no alert.
4. `env.MADEIRA_SIGNING_WARNING = 0`: no row, no alert.
5. `env.MADEIRA_SIGNING_REFRESH = 1`: old offer with Refresh Now/Later, no reminder.
6. Fresh install with onboarding up: no alert until onboarding is closed (it is retried on next active/appear since the key is only set when it shows).
7. Open Settings while the alert is up, and dismiss: no stuck alert.

## Findings
1. (nit, real) Alert collision. `prompt` and the day key are set before the alert is sure to present. If another alert is already up (library `model.error` alert at Library.swift:2762, or the GetHelp "Stopped" alert, a sheet, or a game cover is on screen after `didBecomeActive`), SwiftUI may drop or delay the presentation, and `prompt` stays non-nil while the day key is already used. The old `offerIfDue` has the same shape, so this is consistent, but the reminder is the only warning the player gets. Suggest guarding `warnIfDue` on `LibraryModel.shared.error == nil && current == nil` (or similar) before setting the key, or accept it.
2. (nit) "Doesn't expire soon" for an expired-but-running weekly copy; "Signing" row could show nothing in that case.
3. (nit) Title is not localized (`"Madeira's signing \(summary)"`), though the message is. Pre-existing for the title.
4. None found for compile blockers.

## Author follow-up (Nov 28)
- Nits noted, not changed: a reminder can be used up for the day while another library alert is up (unproven how SwiftUI queues the two alerts; check on device with a test profile). Expired-but-running copy says "Doesn't expire soon" like the existing summary.
