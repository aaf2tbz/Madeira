# diag-log-limits (engine review E008 + E148)

Two small diagnostic-only fixes, each with its own off switch.

## What
1. **E008, `wine_log_write` (ntdll-unix/server_ios.c).** A line passed as `"%s"` is written whole: to stderr, to the UI log callback and to the log file. It is no longer copied into a 1024-byte buffer and cut there. Lines with any other format still go through the 1024-byte buffer. If one of those does not fit, it now ends in `...(cut)` instead of being cut without a sign. The stack buffer stays 1024 bytes, so no stack use is added (this function can run on Wine's 64 KB signal stack).
2. **E148, `[srv-queues]` dump (wineserver/queue_ios.c).** The dump collects up to 512 threads instead of 64. When threads are still left out, the header says so: `---- 512 threads (ml-erE148: N more not shown, cap 512) ----`.

## Why
- E008:
  - `build/ntdll-unix/server_ios.c:64-66`: `char buf[1024]; vsnprintf(buf, sizeof(buf), fmt, args);`
  - `:1176`: `char line[2200]`.
  - `:1215`: `n += ios_ts_wow_stack(x18, line + n, sizeof(line) - n);   /* bnet-wowstack */`. The Battle.net 32-bit stack candidates are added at the end of the line, so they are the first thing cut.
  - `:1217`: `wine_log_write("%s", line);`
  - `:2477`: `char line[3000]`.
  - `:2584`: [xp-api-top] starts a new line only near 2800 bytes.
  - `:3647`: [wprof] `char line[1600]`.
  - Every one of these long writers calls `wine_log_write("%s", line)` or `wine_log_write( "%s", line )` (grep in server_ios.c: lines 1217, 1881-1998, 2454-2693, 3414-3657).
- E148:
  - `build/wineserver/queue_ios.c:4339-4343`: `struct ios_qdump_ctx { int count; struct thread *threads[64]; }`.
  - `:4350`: collection stops at 64.
  - `:4369`: prints the header.
  - `fd_ios.c:1984-1987`: the dump runs every 10 s when `qdump_on` is set.
  - OW2 0.2.91 log (finding E148 link): `/mnt/project-files/logs/ow2-0.2.91-hotpatch-mincore-ipad-2026-11-22.txt` line 16256 "[srv-queues] ---- 64 threads ----", a dump that hit the cap. I took this quote from the finding's link and did not reopen the log.
  - The finding marks queue_ios.c as BCD, so this README describes that code and does not quote more of it.

## Games
Overwatch 2 / Battle.net freeze diagnosis. This patch does not change game behaviour.
- E008: I am sure about the cut. How often real lines pass 1023 bytes is inferred from the field counts in the finding.
- E148: confirmed at the cap in the OW2 log.

## Off switch
```
env.MADEIRA_LOG_LONG_LINES = 0
env.MADEIRA_SRV_QUEUES_ALL = 0
```
- `MADEIRA_LOG_LONG_LINES = 0`: every line is cut silently at 1023 bytes, as before. Only the exact value "0" turns it off.
- `MADEIRA_SRV_QUEUES_ALL = 0`: a cap of 64 and the old header line, as before. Only the exact value "0" turns it off.
- Both keys are read once per process and cached in a static.

ConfigCatalog note: two **new** keys:
- `env.MADEIRA_LOG_LONG_LINES` (bool, default 1, sources build/ntdll-unix/server_ios.c). Note: "0: Wine log lines are cut at 1023 bytes with no mark, as before."
- `env.MADEIRA_SRV_QUEUES_ALL` (bool, default 1, sources build/wineserver/queue_ios.c). Note: "0: the [srv-queues] dump lists at most 64 threads, as before."

## Online
Nothing found. These are Madeira-only loggers; the finding's online check also found nothing.

## Credit
None.

## Test
On the iPad, with Battle.net/OW2:
- `[thread-sample]` lines that contain `WOW eip=...` now end with the closing `wstack-cand=[...]` part, and some of them are longer than 1023 characters.
- `[xp-api]`, `[xp-api-top]` and `[wprof]` lines are no longer cut at about 1023 characters.
- A long line with any other format ends in `...(cut)`.
- With `MADEIRA_DESKTOP=1`, the `[srv-queues] ---- N threads ----` header shows N above 64 when more threads exist. Past 512, the header adds "(ml-erE148: N more not shown, cap 512)".
- A side effect to expect: each 10 s dump can now be up to about 8 times longer.

## Needs rebuild of
ntdll-unix (server_ios.c) and the wineserver (queue_ios.c). No app change in the patch.
