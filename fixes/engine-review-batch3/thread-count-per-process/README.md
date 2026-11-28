# thread-count-per-process (engine review E039)

## What
Wine ends a process when its last thread exits. It finds the last thread with one thread counter, but in Madeira every pseudo-process shares that counter. Now each child pseudo-process has its own counter. A thread exit in one process can no longer end that process because of counts from other processes. The session (the program the app started) keeps the old counter for itself.

## Why
- build/ntdll-unix/thread_ios.c:89 `static LONG nb_threads = 1;` is one static for the whole task. It goes up only in spawn_thread (:1916 `InterlockedIncrement( &nb_threads );`) and goes down in abort_thread (:2225 `if (InterlockedDecrement( &nb_threads ) <= 0) abort_process( status );`) and exit_thread (:2286 `... <= 0) exit_process( status );`).
- A child's boot thread is created with pthread_create (process_ios.c:1086) and is never counted, but it subtracts when it ends through abort_thread or exit_thread. So the count drifts down. At 0, an ordinary thread exit in any process ends that thread's process.
- The fix keys the count by PEB in the existing per-process socket table, like the per-process `exiting` flag already is (server_ios.c:185-190, 229-233). The count is set to 1 for the boot thread when the child registers (server_ios.c:359, next to `exiting = FALSE`). A new thread's TEB->Peb is its creator's (virtual_ios.c:30351), so spawn_thread counts it for the right process.
- A thread whose process already exited has no slot and is not the session. Its count never reaches 0, so it ends only itself, as process_exit_wrapper's orphan branch (server_ios.c:6502-6516) already intends.
- How it is done: thread_ios.c keeps its three uses unchanged. A `#define nb_threads (*ios_nb_threads_cur())` placed after the static routes them, so no other line of the file is touched.

## Games
Black Ops 3: dropped as the cause. The log check found BO3 ends itself: `NtTerminateProcess(handle=0xffffffffffffffff, exit_code=0x0)` and then `[child-end] blackops3.exe status=0x0 lived=46.92s` (bo3-iphone-0.2.101-2209.zip, madeira-log.txt lines 754023 and 767663). Overwatch 2 / Battle.net and Steam (Dock): unproven. No log line marks an exit caused by the shared counter. This fix comes from reading the code.

Behaviour change to know about: a child that another process kills, and whose threads all reach abort_thread, now reaches 0 on its own counter. Its last thread then runs abort_process, which calls process_exit_wrapper (thread_ios.c:2233-2273), so its socket, pool and window are released. Before, the shared counter almost never reached 0 there. Pending pending-prs/upstream-615-ubisoft-split 0006 (MADEIRA_KILL_REAP, default off) tears such a process down from the killer's side, claiming the socket with a compare-and-swap. Whichever comes first wins; the other finds no slot.

## Off switch
```
env.MADEIRA_THREAD_COUNT_PER_PROC = 0
```
Read once. "0" restores one shared count (the old behaviour). Unset or "1" (the default) gives a count per child. ConfigCatalog note: new key, default on, build/ntdll-unix/thread_ios.c. The build thread should regenerate the catalog.

## Online
Upstream Wine has one Windows process per Unix process, so the counter is per process by construction (loader history: https://goma.googlesource.com/wine/+/refs/tags/wine-1.0/loader/pthread.c). I found nothing on a shared counter in a one-process port.

## Credit
None. This is new code.

## Test
In a session that starts helper processes (Battle.net, Steam Dock), look for `exit_process: raw_status=` or `abort_process: status=` lines in a process that did not call NtTerminateProcess on itself just before. These should not appear any more. A child killed by another process should now show `process_exit_wrapper(...): closing child fd_socket=` for its pid soon after the `[srv-kill] kill_process` line, as long as its threads reach the server.

## Needs rebuild of
ntdll-unix
