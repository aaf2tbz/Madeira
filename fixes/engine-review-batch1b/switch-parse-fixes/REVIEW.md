# switch-parse-fixes: review

## Self-review
- **Patch:** `switch-parse-fixes.patch`. It touches:
  - build/ntdll-unix/virtual_ios.c (3 hunks);
  - app/Madeira/MadeiraConfig.swift (flag());
  - app/Madeira/GameRecommendations.swift (16 lines removed);
  - tests/host/check-game-recommendations.py (4 fixture edits plus 1 new assert).
  Apply with `patch -p1` from the Madeira root.
- **Applies cleanly:** yes, by dry-run on copies of pristine 0.2.180. It also stacks after rwx-fail-honest and before diag-quiet-defaults (all three were applied for real in sequence).
- **Clash check:** each pending-prs patch touching these files was dry-run on pristine and on pristine + this patch. The FAILED / "Reversed" counts were the same for all 114. The queued, still-applying list patches (project-zomboid-rec-v3, recommended-working-configs) apply on top, and the recommendations test passes with them.
- **Host checks:**
  - `tests/host/check-game-recommendations.py` on a tree with this patch: all Python checks pass ("103 lists ..."). The Swift part was skipped: no Swift compiler here, and the script says CI must run it with --require-swift.
  - The `ios_x64_rwx_plain_mode` body was extracted, compiled with clang -Wall and run. Results: unset gives -1, "" gives -1, "1" gives 1, "0" gives 0; "false", "off", "10" and "true" give -1.
  - The WIDE_USER_VA and NO_IMAGE_RETIRE hunks were read-checked, not compiled.
  - MadeiraConfig.swift was **not** compiled (no swiftc). The nested `func on(_:)` inside a static func is plain Swift, but it has not been checked here.
  - check-shared-configs.py reports FAILED, the same as on pristine (pre-existing). check-help-report: PASS.
- **Not checked:** behaviour on a device. The Swift compile.

## Laptop compile: pending

## Second review: pending
