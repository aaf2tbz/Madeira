# RESULT: dual-network-download rev 3 (laptop, 2026-12-02T02:17Z)

**PASS with one fix needed: rev 3 drops 183's `[dual-net]` log lines.** Use `rev3-on-183.patch` (here) instead of the patch's new-file hunk.

- **Base problem:** rev 3 was written from the rev 2 file, not from the 183 file. 183 (commit "dual-network-log") added the per-link counters (chunks, MB and fails, plus the first error) and the `[dual-net]` line every 10 s, switch `env.MADEIRA_DUAL_NETWORK_LOG`. Rev 3 as written removes them, and the next off/on test needs them. Also, the 0.2.180 patch creates the file, so it does not apply on 183/184, where the file already exists.
- **Fix:** I three-way merged rev 2 -> rev 3 onto the 183 file. The merge was clean, with no conflicts. `rev3-on-183.patch` (a/b, -p1, app/...) applies with fuzz 0 on both 183 trees (36-step and 37-step) and on the 184 tree. The merged file is `DualNetworkDownload-rev3-on-183.swift`. Onboarding, DepotDownloader and pbxproj are unchanged in rev 3; 183 already has them.
- **Compile:** I typechecked the whole app (184 tree plus the merged file). The only error is the baseline Squeeze one. The new file has only the Swift 6 mode warnings (NSLock in async, captured `done`), the same kind as 183.

## Second review of Rev 3 (not blocking)
1. **Slow stale reuse:** a reused connection that died silently while idle (cellular NAT drop: no FIN, no RST) waits the full 20 s stall guard before the retry on a fresh connection. A server-side close shows up as EOF at once, so it is fine. Suggestion: idle limit 5-10 s on cellular, or a short first-receive timeout on a reused connection.
2. **No proof reuse happens:** if the CDN answers `Connection: close`, rev 3 changes nothing, and the log cannot show that. Suggestion: add `reused=`/`new=` counts to the `[dual-net]` line, then do the test (same game, off then on).
3. **Idle connections left open:** pooled connections are only cancelled on the next `take()` for the same key. After a download, up to 8 per link and host stay open until the server closes them. Small and bounded.
4. **Retry on HTTP errors:** `try?` on the reused attempt also retries real HTTP errors (403/404) once on a fresh connection. Harmless (one extra request). Fail counts stay correct because only the second error is thrown.
5. **Looks right:** a connection goes back to the pool only after an exact-length body with no `Connection: close` and no extra bytes; the lock covers every pool access; the connect guard, cancel-on-error and fallback to URLSession are unchanged; the default is still off.

Not device-tested (only the iPhone shows the speed).

## Added to 185 as step 20 (2026-12-02T03:21Z)
rev3-on-183.patch plus `conns reused=N new=M` on the [dual-net] line. Whole-app typecheck with 02-23: only the Squeeze baseline error.
