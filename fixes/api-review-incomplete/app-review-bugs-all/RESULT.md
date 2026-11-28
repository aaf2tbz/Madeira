# RESULT: app-review-bugs-all

Checked on the Linux laptop against 0.2.180-og.

Reviewed on fix/app-review-bugs (same combined patch): applies alone to 0.2.180, whole-app typecheck PASS, related host tests PASS. Per fix: all PASS, BUT stopped-box-right-game duplicates get-help-screens-tidy's stopped-smart and rejects on top of it (GetHelpView.swift, LogTrail.swift): ship one of them. The other 7 apply on top of the Get Help pair (Localizable.xcstrings needs a JSON merge). See fix/app-review-bugs RESULT.md for the per-fix notes.
