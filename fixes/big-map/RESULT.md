# RESULT: big-map (laptop, 2026-11-30T00:14Z; second review, independent)

**Verdict: PASS WITH NOTES**

Applied on 0.2.181 (the laptop's 181 tree) in the 22:50Z batch order, together with the other batch patches. Swift whole-app typecheck of all of them together: 0 new errors (only the old Squeeze one). ConfigCatalog.generated.swift hunks left out (this tree's catalog is not the regenerated one; regenerate on the PC).

1. Log only: read-only vm_region_recurse_64, at most 16 lines, before allocatePool. No JIT handshake or pool request change.
2. The off switch reads `ProcessInfo.processInfo.environment["MADEIRA_BIG_MAP"]`, and this runs before Wine starts, so madeira.cfg `env.MADEIRA_BIG_MAP = 0` probably does nothing (same pattern as MADEIRA_POOL_OCCUPANTS). Use MadeiraConfig.flag.
3. `share=%d` is given an Int: use %ld (cosmetic on arm64).
Catalog: env.MADEIRA_BIG_MAP.
