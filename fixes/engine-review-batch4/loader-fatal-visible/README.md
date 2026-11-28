# loader-fatal-visible (engine review E197, marker ml-erE197)

Patch: `loader-fatal-visible.patch` (`patch -p1` from the Madeira root). File: `build/ntdll-unix/loader_ios.c` (one hunk, inside the iOS branch of `fatal_error`).

## What
When the unix loader hits a fatal start-up error (for example "failed to load ntdll.dll", "failed to load <wow64 ntdll>"), the iOS branch of `fatal_error` wrote the message only to the system log (os_log) and then ended the thread with `pthread_exit`. Nothing reached madeira-log.txt, the pseudo-process was never reported to the wineserver as ended, and on the session's own boot thread the app kept showing the game as running.

Now it also writes `[Wine ntdll] FATAL: <message>` to stderr (madeira-log.txt), then ends through the existing ml1310 route `ios_unix_fatal_exit(1, ...)` (server_ios.c): `process_exit_wrapper` when this pseudo-process has its own server socket, otherwise the `exit()` shim, which long-jumps back to `wine_process_thread` on the boot thread and calls `pthread_exit` on any other thread.

## Why (0.2.180 lines read)
- loader_ios.c:146-161: the iOS branch formats into `buf`, calls `os_log_error( OS_LOG_DEFAULT, "[Wine ntdll] FATAL: %{public}s", buf );` and then `pthread_exit( NULL );` (no stderr write).
- Callers in the file: :680, :686, :687, :701, :722, :886, :2893 (`failed to load %s error %x`), :3137, :3320, :3645 (grep). Which of them are reachable on iOS was not checked one by one.
- The file already does the same thing for one case only: loader_ios.c:3297-3309 comment ("The pthread_exit() inside fatal_error() ends the boot thread ... the app keeps showing the session as running") and the MADEIRA_WOW_MAIN_FAIL_EXIT block at :3311.
- server_ios.c:6536-6566 `ios_unix_fatal_exit` (ml1310): its own comment says a bare thread end leaves the master socket open, "the server never learns the process died, its waiters hang".
- build/ntdll-unix/shims/wine_ios_exit.h: `exit()` long-jumps on the registered boot thread, otherwise `pthread_exit(NULL)`.

## Games
No reported game is tied to it (no log was read with a fatal loader line, because there would be none in madeira-log.txt today). Expected effect: "black screen / nothing in the log" cases where ntdll, wow64 ntdll or an apiset fails to load now leave a line and end the session. Inferred.

## Off switch
```
env.MADEIRA_LOADER_FATAL_EXIT = 0
```
"0" keeps the old `pthread_exit` end. The new stderr line is written either way (log only). Read once (cached in a static). Note: with `env.MADEIRA_WOW_MAIN_FAIL_EXIT = 0` the WoW64 window failure calls `fatal_error`, which now takes the new route unless this switch is also 0.

ConfigCatalog: new key `MADEIRA_LOADER_FATAL_EXIT` (bool, default 1, category diagnostics / process launch); the build thread regenerates the catalog.

Online: nothing found (port-specific iOS start-up path; upstream exits the process with exit(1), loader.c fatal_error).

## Test
Hard to trigger on purpose. If a prefix is missing an ntdll/wow64 file, the log should show `[Wine ntdll] FATAL: failed to load ...` followed by `[exit-route] ml1310 loader fatal_error (ml-erE197): ...`, and the session should end instead of staying "running".

## Needs rebuild of
ntdll-unix.
