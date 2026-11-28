# REVIEW: diag-log-limits

## Self-review
- E008:
  - The "%s" fast path takes the argument with `va_arg(args, const char *)`, then calls `va_end`. A NULL argument becomes "(null)".
  - Every `"%s"` caller in server_ios.c passes a buffer that snprintf has NUL-terminated (I checked by grep).
  - `getenv`, `strcmp` and `memcpy` are used before the file's later `<stdlib.h>`/`<string.h>` includes, so the patch adds both includes inside the top `#ifdef WINE_IOS` block.
  - No new stack use.
- E148:
  - `ctx.cap` is set before `enum_processes`.
  - `ios_qdump_tid` still loops over `ctx.count` entries.
  - The 512-pointer array adds about 4 KB to the wineserver stack frame of `ios_dump_msg_queues`.
  - With `0`, the header is printed exactly as before.
- Markers: `ml-erE008` (3 places), `ml-erE148` (4 places).
- Applies cleanly: yes. Checked with `patch -p1 --dry-run` on pristine copies, and again after applying the server_ios.c part of batch 1 `engine-review-fixes-2026-11-28/slot-reuse.patch` (the only batch-1 patch that touches these files; its hunks are at 403/445/5381, away from these).
- Other pending-prs: no pending patch changes `wine_log_write` or `ios_qdump_*`. I checked by grep for `char buf[1024]`, `threads[64]` and `ios_qdump` in `pending-prs/*/*.patch` and `*/*/*.patch`. The only hit is `flight-recorder-2-app.patch`, an unrelated app buffer.
- Host checks:
  - I pulled the patched `wine_log_write` out with a stub `wine_ui_log` and built it with `gcc -std=gnu11 -Wall -Wextra -Wformat=2` (no warnings) and `clang -fsyntax-only` (clean).
  - I ran it. Unset or `1`: a 2100-byte "%s" line comes out whole, a 1400-byte "%d %s" line comes out as 1023 bytes ending `...(cut)`, and a short line is unchanged. `0`: both long lines come out as 1023 bytes with no mark (the old behaviour).
  - I pulled the patched `ios_qdump_*` / `ios_dump_msg_queues` out with stub thread/queue structs and Wine's `include/wine/list.h`, and built it with gcc (clean apart from an unused `argc` in the test main).
  - I ran it. Default: 40, 150 and 600 threads give 40, 150 and 512 entries; for 600 the header says "88 more not shown, cap 512". `0`: 150 threads give 64 entries and the old header.
  - I did **not** compile the full server_ios.c or queue_ios.c (they need the Wine/iOS build).

## Laptop compile: pending

## Second review: pending
