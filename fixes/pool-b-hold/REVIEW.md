# REVIEW pool-b-hold-1
## Author self-check (xcl/Halo thread, Dec 1)
- Only runs when the first placeholder exists and the stack/intruder above it is known; start forced >= placeholder end (early-pool-above case cannot hold a run below the pool).
- PROT_NONE reservation, released before the pool request in the same place as the first one; earlyPoolReleased path (second launch in one app run) does not release again: CHECK - B is released only in the first-release branch; on a later launch it is already gone. OK.
- Upper bound 0x180000000 matches pool-split's "between the pool and 0x180000000".
- Risk: the 223 MB mapping's owner cannot map there; it may fail instead of moving if no other hole fits (unproven). Off switch pool-b-hold = 0.
## Second review (laptop, Dec 1; independent reviewer, read-only)
**Round 1 on pool-b-hold-1: FAIL.**
| # | finding | sev | done |
|---|---|---|---|
| 1 | Start = 16MB round-up of the first region above the placeholder only; on a guard+stack+strings stack it lands inside the stack and nothing is held (reviewer reproduced it: `case 12: base=0x0`). | must-fix | **Fixed** in -2: walks up to 8 regions, holds the first free run >= 64 MB. |
| 2 | No log when on but nothing held: looks the same as off. | must-fix | **Fixed**: state 2 / 3 logged. |
| 3 | Stale "pool-b-hold = 0 turns this off" texts. | should-fix | **Fixed**. |
| 4 | Host test modelled the stack as one region. | should-fix | **Fixed**: 3-region stack crossing the 16MB boundary, small mapping above the stack, high stack, early-pool-above, off. |
| 5 | Release paths: only in the first-release branch, before census / pool-pair-below / pool-split B / pool-mid; never twice. If a run never reaches the pool request, the PROT_NONE hold stays (like the placeholder). | note | OK |
| 6 | main-stack-move runs in main() after constructor 101 and moves the stack below 0x140000000; DonorPool and others make no FIXED allocations in that range before the release. | note | OK |
| 7 | Read via madeira_cfg_bool in constructor 101: safe; the game's own file cannot turn it on (MADEIRA_CFG_GAME not set yet). | note | README + catalog say madeira.cfg only |
| 8 | Static data: new globals only. | note | OK |

**Round 2 on pool-b-hold-2: PASS WITH NOTES.** Loop ends (8 hops, lookup failure, no progress, start >= 0x180000000); gap lookups right; no overflow; early-pool-above skips. Note: the early-pool-above case logged "no free run": fixed with its own state 3 and message.

**Verdict: PASS WITH NOTES** (default OFF, app only). Not device-tested.
