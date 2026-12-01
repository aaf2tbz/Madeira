# REVIEW game-page-fix
Status: written Dec 1, NOT compiled, NOT second-reviewed. Needs auto-fix applied first, a laptop compile and a fresh reviewer before 184.
Off switches: present (MADEIRA_GAME_PAGE_FIX, MADEIRA_STOPPED_FIX).
Check when reviewing:
- `@ViewBuilder var gamePageFixRow` in `extension LibraryDetail` uses `private` members of the struct (`entry`, `recommended`, `confirmResetQuick`, `reloadBCD`, `resetToRecommended`): allowed in a same-file extension.
- Two confirmationDialogs for Reset (own @State `confirmResetQuick`, so Advanced's dialog is not triggered).
- `padItem("gp-fix"...)` / `"gp-reset"` ids: check the pad layer "game" ring order and that a missing registration is harmless.
- Alert in GetHelpView: `if let o = center.offer, ... { Button }` inside an alert's button ViewBuilder; the message is now `Text(stoppedLead(offer) + (...))`, parentheses closed on the last line of the message.
- AutoTune.enabled is true by default after auto-fix; with MADEIRA_AUTO_TUNE = 0 the row is hidden.
- Catalog hand-edited: regenerate before the build.

## Laptop second review (Dec 1)
Round 1: FAIL (Stopped-box race, stale config after a box fix, B button, "(in Advanced)", switches). All fixed. Round 2: PASS WITH NOTES; its should-fix fixed. Details in RESULT.md. Verdict: **PASS WITH NOTES**.
