# boot-thread-end (engine review E040)

## What
Sometimes a game ends from one of its worker threads. Its main thread, the one the app waits on, is then killed by the server and used to vanish quietly, so the app kept showing the game as running with a black window. Now, if that main thread is killed after its process has already exited, it leaves the way a normal exit does. The app then sees the session end. The same applies to a child process's boot thread, so its clean-up in ios_child_thread_entry runs as well.

## Why
- The exit shim longjmps only on the boot thread. Any other thread just stops: shims/wine_ios_exit.h:18 `if (wine_ios_exit_initialized && pthread_equal(pthread_self(), wine_ios_main_thread)) {` ... :23 `pthread_exit(NULL);`.
- The app's session ends only when its thread gets back from __wine_main: WineProcessBridge.m:3283 `if (setjmp(wine_ios_exit_jmpbuf) == 0) {`, and later :3341 `g_wine_running = 0;` and :3367 `wineserver_stop();`.
- The known gap is in thread_ios.c:2261-2265: "Still owed: process_exit_wrapper's exit() only longjmps on a pseudo-process's MAIN thread; a non-main thread calling it falls back to pthread_exit ...".
- When the boot thread is killed by the server, it comes to abort_thread through the closed pipe (server_ios.c:698 and :744 `abort_thread(0);`). abort_thread ended it with pthread_exit_wrapper (thread_ios.c:2226).
- The new code is in abort_thread. On a boot thread only, it checks whether process_exit_wrapper has already run for this thread's process, waiting up to 2 s (20 ms polls), because the thread that called ExitProcess may still be in LdrShutdownProcess. If it has, the thread calls exit() with the status the process ended with, so it longjmps as an ordinary exit would. For the session, process_exit_wrapper's session branch now records the session PEB and its status (beside the existing `wine_launched_process_did_exit( status )` call, server_ios.c:6522-6523). For a child, the existing ios_peb_is_dead (server_ios.c:371) is used. The record is cleared in server_init_process.
- Not covered, part 2 of the finding (a process killed by ANOTHER process never runs process_exit_wrapper): this is already pending as pending-prs/upstream-615-ubisoft-split/0006 (MADEIRA_KILL_REAP, default off), so it is not duplicated here. With 0006 on, a killed child is marked dead, and its boot thread then leaves through this patch. A killed SESSION process is still not covered by either. Also not covered: a boot thread that never reaches the server again (for example, one stuck in an in-process wait) stays stuck.

## Games
Black Ops 3, "kill but no exit / black window": this fits but is unproven. No log line I read shows which path was taken. It also covers, in general, "the game closed but Madeira still shows it running" after an ExitProcess on a worker thread.

## Off switch
```
env.MADEIRA_BOOT_THREAD_END = 0
```
Read once. "0" restores the old behaviour: the boot thread pthread_exits. Unset or "1" (the default) turns the fix on. ConfigCatalog note: new key, default on, build/ntdll-unix/thread_ios.c. The build thread should regenerate the catalog.

## Online
Nothing found. Searched Wine's thread exit and nb_threads; no port uses the same one-task model.

## Credit
None. This is new code.

## Test
After a game quits from a worker thread, the iPad log should show `process_exit_wrapper(<status>)`, then `[boot-end] ml-erE040 the boot thread of peb=... was killed after its process ended (status 0x...): leaving through exit()`, then `[WineProc] Wine exited with code <status> (caught by longjmp)`, `[WineProc] stopping wineserver...` and `[WineProc] Wine process thread finished cleanly`. The game window should close and the library should come back. For a child, look for `[Wine child thread] child exited with code` after its `[boot-end]` line.

## Needs rebuild of
ntdll-unix (the app is not changed)
