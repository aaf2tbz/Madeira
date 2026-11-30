# RESULT: dual-network-log (laptop, 2026-11-30T02:31Z; second review, independent of the cloud writer)

- **Apply**: PASS at fuzz 0 on my 0.2.182 tree. **Typecheck**: whole app, 0 new errors (SteamLog.event exists, SwiftSteam/Helpers/SteamLog.swift:26).
- **Review: PASS WITH NOTES (one race to fix)**
  1. **Data race (proven by reading):** in fetch's catch, `noteLog(force: stats.failures[link]! == 1)` reads the dictionary **after** `stats.lock.unlock()`. Another chunk task can be mutating `stats.failures`/`chunks` under the lock at the same moment. A concurrent Swift Dictionary read and write is undefined and can crash. Fix: compute `let first = stats.failures[link]! == 1` inside the locked block and pass `force: first`.
  2. noteLog's locking is right: the `guard ... else { stats.lock.unlock(); return }` path unlocks, the normal path unlocks before SteamLog.event, and both callers call it with the lock released (NSLock, not recursive, so this matters). OK.
  3. The off switch reads `ProcessInfo.processInfo.environment["MADEIRA_DUAL_NETWORK_LOG"]`. Downloads run in the app process, where madeira.cfg `env.*` lines are not exported, so `env.MADEIRA_DUAL_NETWORK_LOG = 0` in madeira.cfg probably does nothing. The existing `enabled` uses the same env pattern plus a Settings key. Suggest `MadeiraConfig.flag("MADEIRA_DUAL_NETWORK_LOG")`.
  4. Privacy: `"\(error)"` for a URLError usually includes the failing URL. Steam CDN chunk URLs can carry query tokens, so the first-failure text could put a token in the log Get Help uploads. Log `(error as? URLError)?.code` or the error without its URL.
  5. Behaviour: `do { return try await ... } catch {}` falls back exactly as `try?` did, CancellationError included. Unchanged.
  6. Cost: one Date() per chunk plus one lock, cheap. Lines at most every 10 s, plus a forced line on each link's first failure.


## v2 recheck (laptop, 2026-11-30T04:11Z): PASS
- The race is fixed: `let firstForLink = stats.failures[link]! == 1` is read inside the lock, before `stats.lock.unlock()`, then `noteLog(force: firstForLink)`.
- Privacy is fixed: `brief(error)` gives "URLError <code>", "NWError <text>" or the type name only, with no URL.
- The switch is `MadeiraConfig.flag("MADEIRA_DUAL_NETWORK_LOG", fallback: true)`. MadeiraConfig is in the same app module, so SwiftSteam sees it (whole-app typecheck on 182: 0 new errors).
  - The flag is cached for 1 s under its own lock, so it is safe from the download tasks.
  - noteLog calls it once per chunk (about 16/s at 16 MB/s), well under the 200/s `[cfg-calls]` warning.
- noteLog still unlocks on every path and is called with the lock released. Behaviour is unchanged (the fallback to URLSession stays).
