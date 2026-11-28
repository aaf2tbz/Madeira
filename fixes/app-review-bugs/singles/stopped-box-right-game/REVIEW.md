# Review: stopped-box-right-game (second reviewer, read-only, no compiler)

## Verdict
OK with nits.

## Files touched
GetHelpView.swift (GetHelpTarget.noWindow; GetHelpCenter.stopped, offerChecks, isInstaller, gameStarting; GetHelpOffer message), LogTrail.swift:448 (`play`) and :467 (`began`), Localizable.xcstrings (1 key; the old "It closed unexpectedly..." key already exists at ~line 30204).

## Compile risks
- `offerChecks` is `nonisolated static let` in a @MainActor class, with `MadeiraConfig.flag` (not actor-bound). OK. `isInstaller` and `gameStarting` are `nonisolated static`. OK.
- In `stopped` (nonisolated) the new early `LogStore.shared.log(...)` runs off the main thread. `LogStore` is not @MainActor (`final class LogStore: ObservableObject`, LogStore.swift:4) and LogTrail already logs from background threads. OK.
- `offerChecks` read inside `MainActor.assumeIsolated { }` closure, `shared.offer = GetHelpTarget(title:windowsPath:reason:noWindow:)`: the memberwise init order follows property order (title, windowsPath, reason, error, onStartScreen, noWindow); skipping defaulted `error`/`onStartScreen` is allowed. OK. `GetHelpTarget` stays Equatable (Bool added).
- `Text(cond ? L(a) : L(b))` is two Strings, one `Text`. OK.
- LogTrail.swift:448 `GetHelpCenter.gameStarting(...)` is called from a nonisolated static; the method is nonisolated. OK. Line 467 is after `lock.unlock()`, so no lock is held while dispatching.

## Behaviour check
- (1) Stale offer: `gameStarting` runs on the main queue after `LogTrail.play/began(fresh)`. `stopped()` also dispatches to main, so ordering is FIFO. Offer from the previous run is dropped when the next game starts. It also covers a real case: crash of A -> player taps Play on B quickly, the "A Stopped" alert never appears over B.
  Gap: if A's `[game-end]` is written after B started (`finished` can run late, "Wine still running 90 s after", LogTrail.swift:~552), the offer for A is created after B's `gameStarting` and is not dropped. Unchanged from before. The README already says the cause is unproven.
- (2) Installer skip: matches file name only, contains setup/install/unins/redist/dxsetup (`dxsetup` is redundant with `setup`). Runs before the main dispatch and also covers the "Madeira closed while it ran" call (LogTrail.swift:424). That is fine and logged. False positives: a game exe whose name contains "install" or "setup" (e.g. "InstallShield", a game called "Setup..."), then the player gets no Get Help offer after a crash. Acceptable, say so.
- (3) The "no window" text: `why.hasPrefix("it stopped before its window showed")` matches the string built at LogTrail.swift:544 and passed as "\(why); \(code)" at :565. Verified. Only that branch gets the new text; a start failure (`reason` set) never reaches `stopped`.
- Off switch: `MADEIRA_STOPPED_OFFER_CHECKS=0` makes `offerChecks` false: installer check skipped, `gameStarting` returns at once, `noWindow` always false, message is the old text (via L(), the same catalog key as the old literal). One subtle difference: old code used `Text("literal")` (LocalizedStringKey); new uses `Text(L(...))` verbatim. Same output. Off = old behaviour.

## Other games/screens affected
All games: every `play` and fresh `began` now clears `GetHelpCenter.offer`. Fix-check / works-now / rate card hide while `center.offer != nil`, so dropping an offer lets those appear sooner (intended, but note `fixAsk` for a previous game can appear as soon as the offer is dropped, though `model.current` is set during a run so it stays hidden). `launchError` already sets `offer = nil` so no conflict. Dock/launcher starts via `began` are covered. No change for `open`/`startOpen`.

## Invariants
- Only `offer` is cleared; `open`, `startOpen`, `fixAsk`, `worksAsk`, `rateAsk`, `lastShown` untouched.
- `stopped()` must still set `offer` for real crashes of real games with the same text as before when the window did show.
- Skips and drops are logged with "[get-help] offer:".

## Golden checks to do on device
1. Crash game A (window never shown): alert "A Stopped" reads "It stopped before its window opened...". Crash a game that did show a window (exit code != 0): reads "It closed unexpectedly...".
2. Let A crash and leave the alert unanswered (or leave the library hidden), start game B: no alert for A over B; log shows "dropped, B is starting".
3. Run an installer-named exe (e.g. vortex-setup.exe) that fails: no alert; log shows "skipped".
4. A normal game exe that crashes still offers Get Help.
5. `env.MADEIRA_STOPPED_OFFER_CHECKS = 0`: A's alert can again appear over B; installer crash offers again; old wording.
6. Get Help auto-open (launchError) and Play Again from the sheet still work; Play Again does not leave a stuck alert.
7. Check a localized device (e.g. de) shows the translated new text.

## Findings
1. (nit) Late `[game-end]` (see Behaviour) is not covered; consider also clearing offers whose title differs from the current `model.current` when set, or dropping at `stopped()` if another game has already started. Optional.
2. (nit) Installer filter is a substring test on the file name, so names like "Reinstall..." or a game named "Setup" match. Low impact.
3. (nit) `gameStarting` drops an offer even for the same game restarted. That is intended (player is retrying).
4. None found for compile blockers or an incomplete off switch.
