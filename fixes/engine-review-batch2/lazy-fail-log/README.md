# lazy-fail-log (engine review E133, marker ml-erE133)

## What
When a lazy pipeline fails to build at its first draw (or dispatch), Madeira skips that pipeline's draws for the rest of the session. That part does not change. Before this patch, only the first 8 such failures were written to the log, so later failures (later missing objects) were silent. Now every failed pipeline is logged with its shader names and a running count. The periodic "pso time" summary line also gives the total number of failures.

Each pipeline can fail only once, because the failure clears `p->lazy` / `p->lazy_cs`. So "every failure" already means one line per pipeline, with no repeats.

## Why (pristine 0.2.180, madeira-d3d12/src/pe/madeira_d3d12.c)
- 6253 `p->lazy = 0;   /* draws with it are skipped from now on */`
- 6254 `if (n <= 8) d3d12_log("[madeira-d3d12] lazy pipeline failed at first draw ...`
- 6275-6276 is the same for compute (`p->lazy_cs = 0;` and `if (n <= 8) ...`).
- 1064-1071 `mad_pso_time_report`: the summary line counts lazy pipelines that were built (`g_pn_realize`) but not the ones that failed.
- 10504: that summary runs from `mad_skip_report()` once every 3000 lists.

## Games
- Subnautica 2, confirmed in a log: /mnt/project-files/games/subnautica-2/logs/cameron-test11-nov12-runs.txt lines 71299, 81611 and 83164 have `lazy pipeline failed at first draw (vs 'Main', ps 'MainPS'); its draws are skipped`. Before each one (71298 and so on) Metal gives the reason: `Fragment shader does not write to render target color(0), index(1) that is required for blending`. That is a dual-source blend factor with a pixel shader that has no second output. **This patch does not fix that failure.** It only makes such failures visible. pending-prs/d3d12-dual-source-mrt fixes a different dual-source error (a dual-source factor used with multiple render targets), so it does not cover this one either. Inferred: the Subnautica cause needs its own fix.
- Cyberpunk 2077: unproven. The finding lists it, but no full log of it is in /mnt/project-files.

## Off switch
```
env.MADEIRA_D3D12_LAZY_FAIL_LOG = 0
```
"0" brings back the 8-line cap and the old summary line. One small difference stays: the failure line itself now always ends with "(failed N)". Unset or "1" gives the new behaviour. Any other value also gives the new behaviour. The value is read once and cached.

ConfigCatalog: new env key MADEIRA_D3D12_LAZY_FAIL_LOG (default on). The build thread needs to regenerate the catalog.

## Online
I searched "dxmt pipeline failed draws skipped" (part of the review's online check) and the Metal error text "Fragment shader does not write to render target ... required for blending". I found nothing specific to Madeira or DXMT. The search only turned up general Apple forum threads. Upstream code was not used.

## Credit
None (own code).

## Test (iPad log)
- Every `lazy pipeline failed at first draw (vs '...', ps '...'); its draws are skipped (failed N)` line is there, with N counting up past 8 when there are more failures.
- The `pso time (periodic): ... lazy pipelines built at first draw X ms (N FAILED, their draws skipped)` line.
- Just before each failure line there should be an `ml1049 <vs name>: Error Domain=...` line. Note that mad_log_nserror has its own cap of 40 lines (F:10908 `InterlockedIncrement(&said) > 40`), which this patch does not change.

## Needs rebuild of
madeira-d3d12
