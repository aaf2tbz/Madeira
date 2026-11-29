# RESULT: app-review-bugs

Checked on the Linux laptop against 0.2.180-og.

## Compile: PASS
- app-review-bugs-all.patch applies alone (`patch -p1` at the root); Localizable.xcstrings stays valid JSON; whole-app swiftc typecheck (iOS SDK, all files): only the old Squeeze iOS 17.5 error, nothing new. Host tests check-get-help, check-get-help-files, check-recommended-after-get-help, check-onboarding, check-signing-refresh: PASS before and after.
- All 8 singles apply alone, each clean.

## Overlap with the queued Get Help patches: CLASH (one fix is a duplicate)
- With get-help-screens-tidy + get-help-froze-button applied first (their order), the all-patch REJECTS in GetHelpView.swift (3 of 4 hunks) and LogTrail.swift (1 of 3). All from **stopped-box-right-game**: get-help-screens-tidy's "stopped-smart" (env.MADEIRA_STOPPED_SMART) already does the same job: no "Stopped" box for installers/helpers, an older offer goes when a new game starts, words that say why, and the library stage shows the box's game. Ship ONE of them. If get-help-screens-tidy ships, DROP stopped-box-right-game (its "It stopped before its window opened" text is the only part stopped-smart may not have).
- The other 7 singles in order on top of both Get Help patches: code applies (find-on-steam-keep-name hunk 1 fuzz 1, offset 27: lands in LibraryDetail as meant); only Localizable.xcstrings rejects (every single inserts at line 1: merge by JSON). Whole-app typecheck of that tree: only the Squeeze error. Same host tests PASS.
- With the all-fixes tree (wcp-import, steam-layout-import, library-scroll-shadow, editor-plain-labels etc.): the all-patch applies, offsets only (Library.swift +2, NewLook +20, RunStatus +6).
- So: the build needs a combined patch WITHOUT stopped-box-right-game, rebased on the Get Help pair (I did not write it: code changes are yours).

## Review (per fix). All flags default ON (MadeiraConfig.flag fallback true).
- copy-settings-real: PASS. Copies title + build, launch arguments, switches and the game's own config text (bcd.configText); OFF = old copy.
- ipad-this-device-label: PASS WITH NOTE. thisDevice is already L()'d, and ExternalDrivesSection wraps it in L() again (a no-op lookup, harmless). The place strings are only compared within the same run, so a cached translated name is consistent. One more literal "This iPhone" remains only as the OFF value.
- signing-expiry-warning: PASS. Only when the refresh is off and the copy is weekly; once a day (same key as the offer); never signs in; OK-only alert.
- find-on-steam-keep-name: PASS WITH NOTE. "Made from the file name" matches Library.swift:1730 (file name without extension, _ -> space). A title Madeira set some other way (store/Steam import) is now kept too, so Find on Steam no longer renames those: probably wanted.
- stopped-box-right-game: PASS on its own, but DUPLICATE of get-help-screens-tidy stopped-smart (above).
- badge-after-stop: PASS. Per-path flag in UserDefaults; cleared by a run that showed a window without a crash; nil (player quit before a window) changes nothing.
- shared-setup-show-all: PASS. Shows launch arguments (with a trust warning), settings and switches; the config goes through a plain-key filter (I checked every ConfigCatalog key and the recommended lists: all pass it, none would be dropped); dropped lines are logged.
- onboarding-translate: PASS. L() on the helper strings; "Pair on this %@" needs that key in xcstrings (it is in the patch).
- ConfigCatalog entries for the 8 flags are still missing (as CHECK says).


## app-review-bugs-all-2 (2026-11-29T06:04Z, laptop rebase)
REPLACES app-review-bugs-all.patch. Base: 0.2.180 + get-help-screens-tidy + get-help-froze-button (apply those two first; `patch -p1` from the Madeira root). Applies clean there.
What changed against rev 1: only the stopped-offer-checks part, which collided with the Get Help pair:
- noWindow is added at the end of GetHelpTarget; the offer passes cause: (stopped-smart) and noWindow:.
- The alert text: stopped-smart's own cause sentence first, else "It stopped before its window opened..." when no window showed, else the old text.
- gameStarting() and its LogTrail call are DROPPED: the Get Help pair's sessionStarted() already drops a leftover offer when the next game starts (this was the "stopped-box duplicate" in the earlier review).
- offerChecks / isInstaller (the installer skip) kept as in rev 1.
Checks: whole-app typecheck clean (Squeeze baseline only); check-get-help exit 0.
Test follow-ups (test-only): tests-check-game-setup-share.patch (the harness compiles GameSetupShare.swift alone: a MadeiraConfig.flag stand-in for shared-setup-show-all), tests-check-run-status.patch (VoiceOver label now "Stopped last time. Why this rating" after a stop, badge-after-stop). Both exit 0. check-translations fails on plain 0.2.180 as well (not from this fix).
