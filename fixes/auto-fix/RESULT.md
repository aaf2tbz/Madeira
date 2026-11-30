# RESULT: auto-fix (laptop, 2026-11-30T00:14Z; second review, independent)

**Verdict: PASS WITH NOTES — changes default behaviour; needs your decision**

Applied on 0.2.181 (the laptop's 181 tree) in the 22:50Z batch order, together with the other batch patches. Swift whole-app typecheck of all of them together: 0 new errors (only the old Squeeze one). ConfigCatalog.generated.swift hunks left out (this tree's catalog is not the regenerated one; regenerate on the PC).

1. `MADEIRA_AUTO_TUNE` now defaults ON (fallback: true) for every game. The jit-pool-auto lines (pool-split, NOCOPY) are removed on the next run that ends crashed or killed, whatever the cause, and after 3 short played runs. In 181 they stayed.
2. The ban does not stop JITPoolAuto. After a takeOut, the next EXHAUSTED re-adds the lines, and startTrial then skips (the rule is in `tried`), so the lines come back for good after one extra failed start.
3. Unproven: a relaunch without reopening Madeira still has the old pool size, so it could fail and take the lines out before they ever applied.
4. With all four switches 0 it behaves exactly as 181.
5. **Privacy**: a "Worked" after 60 s now sends `install_id` (a UUID that stays the same per install) plus up to 12 config lines (the first 12 alphabetically), cut before the server's key filter. So `args = ...` (only PrivacyScrub'd) leaves the device. Filter to the allowed keys on the device. The doc comment on answerRate ("Nothing personal") is now out of date.
6. **Server** (diff only; the source is not on the laptop):
   - The id regex `/^[0-9A-Fa-f-]{36}$/` is spoofable, and the app key ships in the app. Only the 3-networks rule and Cameron's review stop fakes.
   - vouchLines stores the raw ip in KV.
   - linesHash covers the whole per-device config, so 3 devices will rarely match and learning will seldom trigger.
   - No server test.
7. Threading OK (main). AutoFixSection.body reads files on every redraw (minor).
Catalog: env.MADEIRA_AUTO_TUNE (default 0 → 1), MADEIRA_AUTO_FIX_TWICE, MADEIRA_AUTO_FIX_BUTTON, MADEIRA_AUTO_FIX_LEARN. KillList can only switch them off once they are in the catalog as .bool.


## In 183 (2026-11-30T16:26Z, laptop)
Added to fix/build-0.2.183 as step 35, with step 36 holding the laptop's fixes. The second review of 36 is PASS WITH NOTES.
- **Privacy**: the lines are now filtered on the device before anything is sent. Only catalogued bool, int or choice keys with a matching value pass. Int means an Int or 0x plus hex. args, paths and unknown keys never pass. install_id is the random per-install UUID.
- **Pool lines**: a run in the same app process as the write no longer judges them. The open-run marker stores the run's process (auto-tune-proc). JITPoolAuto does not add them back after a takeOut, so there is no extra failed start.
- **Off switch**: env.MADEIRA_AUTO_TUNE = 0 (MadeiraConfig.flag) turns off all of it.
- **Server** (not fixed here): the id check is spoofable and the raw ip is stored.
- **Note**: `tried` is never cleared. After a takeOut or Undo, the pool lines stay off for that game.
