# RESULT: mem-split (laptop, 2026-11-30T00:14Z; second review, independent)

**Verdict: PASS WITH NOTES**

Applied on 0.2.181 (the laptop's 181 tree) in the 22:50Z batch order, together with the other batch patches. Swift whole-app typecheck of all of them together: 0 new errors (only the old Squeeze one). ConfigCatalog.generated.swift hunks left out (this tree's catalog is not the regenerated one; regenerate on the PC).

1. It only adds text to the log line and reads the overlay's own counters (MB).
2. The off switch reads `ProcessInfo.processInfo.environment["MADEIRA_MEM_SPLIT"]`. madeira.cfg env.* lines reach the process environment only when WineProcessBridge starts Wine, so memory warnings before the first game in a run ignore it. Fix: `MadeiraConfig.flag("MADEIRA_MEM_SPLIT")`.
Catalog: env.MADEIRA_MEM_SPLIT.
