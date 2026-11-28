# boot-thread-end: review

## Self-review
- What I read: shims/wine_ios_exit.h (all); thread_ios.c:2218-2340; server_ios.c:600-750 (ios_defer_section_abort, send/read errors), 6429-6566 (process_exit_wrapper and its orphan and session branches), 7275-7300; process_ios.c:943-1040, 4953-5220 (NtTerminateProcess); WineProcessBridge.m:340-470, 3270-3450; ContentView.swift:3760-3850; wine/server/process.c:826-840, 888-905, 1037-1062.
- The longjmp happens only after process_exit_wrapper has recorded the end. So the exiting thread has already passed LdrShutdownProcess, wine_launched_process_did_exit has been called, and the session's socket has been (or is being) closed. wine_process_thread's wineserver_stop does not cut a shutdown short.
- The cost when a boot thread is aborted while its process is still alive (TerminateThread on the main thread, a fault-breaker diversion): it waits 2 s, then pthread_exits as before. That thread's server side is already gone.
- With the old shared counter, abort_process can run first in abort_thread. That path was already there and still wins. With thread-count-per-process applied, a dead child's boot thread gets the orphan count, so it reaches this check.
- If a longjmp happens while the thread holds a unix-side lock, the lock is left held. pthread_exit already does the same today; this is not new.
- Applies cleanly: yes. On pristine: no offsets. On batch 1 + batch 2 (all2): server_ios.c offsets 173-175, no fuzz. With thread-count-per-process (and child-boot-fail-exit, and out3/stuck-store-own-loop) on top: applies, thread_ios.c offset 26.
- Host check: the same stub harness as thread-count-per-process (scratchpad/host-e039-e040/harness.c), with ios_boot_thread_end_if_process_ended, abort_thread and ios_process_has_ended copied verbatim. gcc -Wall and clang -fsyntax-only are clean. Runs: an ended session plus an aborted boot thread longjmps with the recorded status (7); a live process falls through to pthread_exit_wrapper after the wait. Not checked: the full iOS compile, the app side, and behaviour on a device.

Laptop compile: pending

Second review: pending
