# RESULT: gethelp-remove-lines (laptop, 2026-11-30T00:14Z; second review, independent)

**Verdict: PASS WITH NOTES**

Applied on 0.2.181 (the laptop's 181 tree) in the 22:50Z batch order, together with the other batch patches. Swift whole-app typecheck of all of them together: 0 new errors (only the old Squeeze one). ConfigCatalog.generated.swift hunks left out (this tree's catalog is not the regenerated one; regenerate on the PC).

1. **Bug**: in apply(), `if gone > 0 { switch result { case .already, .failed: result = .added(gone)` turns a remove-only Apply into `.added`. It shows "Applied · Undo", but Undo cannot restore removed lines, and with an older Get Help record Undo reverses that unrelated change. It also hides a failed add.
2. CRLF files match (\r trimmed). The added comment rows are LF-only, so line endings become mixed. Harmless.
3. The same line sent twice gives a duplicate SwiftUI id in `ForEach(removals(answer), id: \.self)`.
4. `L("Remove: %@")` needs translating, and the "Remove:" rows are green like the add rows.
Catalog: env.MADEIRA_GET_HELP_REMOVE.
