# RESULT: game-page-fix (laptop, Dec 1)

**PASS WITH NOTES, in 184 as step 07 (fix/build-0.2.184, 07-game-page-fix.patch).** Off: env.MADEIRA_GAME_PAGE_FIX = 0, env.MADEIRA_STOPPED_FIX = 0 (both default on, MadeiraConfig.flag).

- Rebase: the old pending-prs/auto-fix was NOT applied again (183 has auto-fix, steps 35/36). game-page-fix.diff applied on the 184 tree with offsets; symbols checked (AutoTune.fixThisGame / FixResult, pendingOffer, resetToRecommended, reloadBCD, GameRecommendations.question, padItem). The hand edit of ConfigCatalog.generated.swift was dropped; the 2 keys are in gen-config-catalog.py (regenerate on the PC).
- First independent review: FAIL. Fixed:
  1. Race: the Stopped box is set up before auto-tune's log scan finishes, so the button mostly never showed on the second identical crash. Now auto-tune tells GetHelpCenter when its scan is saved, and the box shows again (0.4 s later) when that changed whether a fix is waiting. Log: `[stopped-fix] <game>: Fix this game is ready now; the Stopped box shows again`.
  2. A fix from the box left an open game page with the old config text (typing in "This game's config" would write it back). The box posts AutoTune.configChanged; the page reloads.
  3. B on the pad left the page with the new Reset question open: lookBack guards it.
  4. "Get Help (in Advanced)" -> "Get Help (below)": Get Help is on the page.
  5. Fix now follows Advanced's switches (GetHelp.enabled, auto-tune, MADEIRA_AUTO_FIX_BUTTON) in both places; Reset shows for every entry, as in Advanced. Fix is not shown for desktop entries.
  7. The page note is cleared on Reset.
- Re-review: PASS WITH NOTES. Its should-fix (an old box coming back if another game started in the 0.4 s gap) is fixed: no re-show when a game runs, a sheet is open or a start error took over. The Stopped-box Fix now logs its result.
- Notes left: the Stopped-box Fix closes the box with no text (the log and Advanced show what was added); a waiting offer may come from an earlier session, so "the same way twice" may not be literal; iOS must accept the alert again after 0.4 s (check on device).
- Texts: 2 new texts translated in 6 languages; the rest already existed. check-translations: no new failures.
- Host tests PASS: new check-game-page-fix.py (text checks), check-game-recommendations.py and check-get-help.py (updated for the new lookBack guard), check-library-*.
- Swift whole-app typecheck: 0 new errors (only Squeeze).
- Not device-tested.
