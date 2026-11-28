# getctx-suspend-window (engine review 2026-11-28, E206, marker ml-erE206)

## What
For a cross-thread GetThreadContext the wineserver Mach-suspends the target thread, reads its registers and resumes it. The target is a thread of the same app. Between the suspend and the resume the server read two config switches (which mallocs and reads madeira.cfg) and printed two log lines with fprintf. If the target was stopped while it held the malloc lock or the stderr lock, the server thread waits for ever and every Wine process in the session hangs.

This patch reads the switches before the suspend and prints the two log lines after the resume, from the values it already captured. The register capture itself is unchanged.

## Why (0.2.180 pristine, read)
- build/wineserver/mach_ios.c:959 `if (thread_suspend( port )) ...`; :1189 `thread_resume( port );`.
- Inside that window: :983 `ios_ctx_fp_enabled()` and :1054 `ios_ctx_frame_enabled()`; both call `madeira_cfg_get` (:918, :934) at most once a second; build/madeira_cfg.h:157 `buf = (char *)malloc(MADEIRA_CFG_MAX);` and then file I/O. The first ios_ctx_frame_enabled call also does an fprintf (:936-938).
- :1081 `fprintf( stderr, "[ctx-frame] ml716 ...` and :1162 `fprintf( stderr, "[srv-getctx] ml715 ...`, the first 48 calls each.
- :1178 `ios_real_suspend_enabled()` (getenv, plus an fprintf when the value changes, :538-549) and `rs_flag_ok` (fprintf on a bad flag, :576-585).
- Every server-side suspend and GetThreadContext runs this (wine/server/thread.c:1037, :1109).
- The file itself warns about the same risk for real suspension: mach_ios.c:528-531 ("freezing a thread that holds the malloc lock ... can deadlock the suspender").
- Checked that the rest of the window does not allocate: ios_safe_read (:492-500), ios_read_kernel_stack (:503-510), ios_wow_capture (:747-782) and the inline ios_process_is_wow64 (wine/server/process.h:161) have no printf, malloc or getenv.

## Games
Anything that uses SuspendThread + GetThreadContext: Unity/Mono and .NET garbage collectors (Raft, tModLoader, Subnautica 2), crash reporters, Battle.net/OW2. A link to the Battle.net freeze is unproven. The hang is inferred from the code; no log proves it.

## Off switch
```
env.MADEIRA_GETCTX_SAFE_WINDOW = 0
```
Read once (getenv, on the first capture, before its suspend). Exactly "0" restores the old order; anything else (or unset) is the new order. The first capture logs `[srv-getctx] ml-erE206 safe window on` (or `off (MADEIRA_GETCTX_SAFE_WINDOW=0)`).

ConfigCatalog note: new key `MADEIRA_GETCTX_SAFE_WINDOW` (default 1; "0" = old order). The build thread regenerates the catalog.

## What it does not change
- With `MADEIRA_REAL_SUSPEND=1` (opt-in) the first logical suspend keeps the target stopped after return (:1178-1183). The server then runs on with a stopped thread, which is the risk :528-531 already names. This patch does not touch that.
- The log lines keep their text; only the moment they are printed moves (after the resume, still in the same call).

## Online
Finding's online check: nothing found (terms: wine thread_suspend mach context deadlock); Madeira-only code.

## Test
On the iPad: one `[srv-getctx] ml-erE206 safe window on` line at the first capture, then the usual `[ctx-frame] ml716` / `[srv-getctx] ml715` lines with the same fields as before. A Unity/.NET game that used to freeze with the server stuck should not freeze in this way any more (not proven).

## Needs rebuild of
wineserver (libwineserver.a).
