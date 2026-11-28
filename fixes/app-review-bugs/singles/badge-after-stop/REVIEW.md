# Review: badge-after-stop (second reviewer, read-only, no compiler)

## Verdict
OK with nits.

## Files touched
RunStatus.swift (`RunBadge.lastRun/stoppedLastTime/afterStopEnabled`, `RunStatusPill`), LogTrail.swift:575 (in `finished(wineDone:)`), Localizable.xcstrings (1 key, "Stopped last time").

## Compile risks
- `RunBadge` is a plain `enum` (RunStatus.swift:26), not @MainActor, with static vars already. `lastRun` is callable from `LogTrail.finished`, which is nonisolated. OK. `UserDefaults.standard.dictionary(forKey:) as? [String: Double]` is fine; the dictionary is stored as `[String: Double]` property list. OK.
- LogTrail call: `stopped: stoppedByItself ? true : (!badEnd && crash == nil && shown != nil ? false : nil)` has parameter type `Bool?`, so `true : (... ? false : nil)` type-checks with the contextual type. Slightly hard for the type checker but fine. All of `stoppedByItself`, `badEnd`, `crash`, `shown`, `windowsPath` (String?) are in scope there (LogTrail.swift:568-575). `lastRun(windowsPath: String?, ...)` matches.
- RunStatusPill: `let stopped = ...` before `Button` inside `body` (the existing `let status` is there, so `body` already allows local statements). `if stopped { ... } else { ... }` inside HStack, then `if !stopped, let result = ...`. OK. `status.result`, `status.retest` unchanged.
- Accessibility label expression `(stopped ? L(..) : status.tier.word) + ". " + L(..)` is all String. OK.

## Behaviour check
- Matches README. `finished` records: stoppedByItself (no `reason`, Windows error / exit code != 0 / no window) -> store timestamp; badEnd false, no crash, window shown -> clear; otherwise (player quit, or crash with no bad exit, or bad exit after quit) -> unchanged. Key is the lowercased Windows path (same on write and read; `LibraryEntry.windowsPath` equals `session.windowsPath`, set from the entry in `play`/`began`).
- Off switch: `afterStopEnabled` false -> `lastRun` does nothing and `stoppedLastTime` returns false, so the pill is exactly the old view (same Image/Text; the `!stopped` guard is true). Off = old behaviour. Nothing is written when off (old stored values are ignored).
- Cover marks (`RunStatusMark`) and "Why this rating" content unchanged.
- The pill does not observe UserDefaults, so it updates when the page re-renders (README says so). Because `finished` runs after the library comes back, a pill already on screen (game page open behind the player) could show "Runs well" until something else redraws it. Needs device check.

## Other games/screens affected
Every `RunStatusPill` use: Library.swift:7243 and :7256 (game page), RunStatus.swift:690 (grid) and :1035 (banner), SteamGames.swift:1389. All desktop entries and stage2 are excluded already. Tapping the pill still opens "Why this rating" which explains the tested rating, not the last run, so the tap target no longer matches the pill text (nit).

## Invariants
- A clean run (window shown, no bad exit, no Wine crash) clears the flag; a quit before a window never changes it.
- No effect on the tested tier or `retest`.
- Storage is per Windows path (case-insensitive), one `[String: Double]` in UserDefaults `madeiraLastRunStopped`.

## Golden checks to do on device
1. Crash a game that shows "Runs well": back on the game page the pill is orange "Stopped last time"; VoiceOver says "Stopped last time. Why this rating".
2. Run it again to a clean quit: pill returns to its rating.
3. Start a game and press Stop before any window shows: pill unchanged either way.
4. Game whose launcher exits with code 1 on normal quit (some launchers do): check it does not stick on "Stopped last time" (same trigger as the existing Get Help offer).
5. Pill while the game page is open during/after the run (stale redraw), grid pill, banner pill, Steam screen pill.
6. `env.MADEIRA_BADGE_AFTER_STOP = 0`: always the tested rating, even if a value is stored.
7. Device language de/ko: pill text fits the capsule (longer strings: "Zuletzt abgebrochen", Russian "В прошлый раз остановилась" is long at large Dynamic Type; the `· device` suffix is hidden while stopped).

## Findings
1. (nit) Taps open the tested rating's explanation; consider one line in Why this rating saying the last run stopped (not required).
2. (nit) Stale redraw as above; if it shows, post `objectWillChange` via an existing published object (e.g. `LibraryModel`) in `finished`.
3. (nit) Installer exes launched from the library that exit non-zero will now show "Stopped last time", while stopped-box-right-game skips them for the Get Help alert. Inconsistent but harmless; `isInstaller` could be reused.
4. (nit) The stored map is never pruned (removed games). Negligible.
5. None found for compile blockers.
