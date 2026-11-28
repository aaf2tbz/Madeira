# child-boot-fail-exit (engine review E041)

## What
A child process whose start-up fails after it has registered with the wineserver now ends the way an ordinary exit does. Its server socket is closed, so the parent's CreateProcess returns with an error and does not wait forever. Its slot, JIT pool copies and window are also released.

## Why
- In build/ntdll-unix/process_ios.c:974-1000 (a madeira-bcd block, described here, not quoted), a boot failure closes the child's server socket only when the failed stage is in a fixed list of early stages (:982-983). The socket is closed only inside that loop (:992).
- The later stages are named in build/ntdll-unix/loader_ios.c: `CHILD_STAGE( "server_init_process_child" )` :4041, then "unix_init_startup_info" :4072, "init_thread_stack" :4099, "load_wow64_ntdll" :4111, "load_apiset" :4124 and "load_child_ec_ntdll" :4135. CHILD_BOOT_FAIL (:3816-3824) just returns to ios_child_thread_entry, and for those stages nothing closes the socket.
- The parent's wait has no upper bound: process_ios.c:3106 `while (NtWaitForSingleObject( process_info, FALSE, &poll ) == STATUS_TIMEOUT)`, with a 50 ms poll (:3105).
- After registration, the socket is in the per-PEB table: server_ios.c:7489 `ios_register_proc_socket( ios_jit_current_peb(), child_fd_socket );`. The existing ios_unix_fatal_exit (server_ios.c:6549-6566) already does what is needed. When the calling pseudo-process has its own socket, it calls process_exit_wrapper, which closes that socket and releases the slot, pool and window (server_ios.c:6440-6496). Otherwise it calls the plain exit().
- The server ends a process whose socket closes: wine/server/process.c:831-838 (`kill_process( process, !process->is_terminating );`).
- Found while reading: "virtual_alloc_thread_data" (loader_ios.c:3885-3887) also comes before the server, but it is missing from the early list. Its socket was never closed either. This patch closes it.

The new code goes after the madeira-bcd block. The block itself is unchanged. On a later stage, the child calls ios_unix_fatal_exit(STATUS_DLL_INIT_FAILED). This runs on the boot thread, so its exit() longjmps back to the setjmp at process_ios.c:963, and the normal clean-up at :1001-1033 runs.

## Games
Battle.net (Overwatch 2) and Steam (Dock) launcher-to-game hand-offs that hang on "starting". This is inferred and unproven: no log has tied one of these hangs to a late boot failure.

## Off switch
```
env.MADEIRA_CHILD_FAIL_EXIT = 0
```
Read once. "0" restores the old behaviour (the socket stays open). Unset or "1" (the default) turns the fix on. ConfigCatalog note: new key, default on, build/ntdll-unix/process_ios.c. The build thread should regenerate the catalog.

## Online
Nothing found. Searched for a Wine CreateProcess hang when a child fails before init_process_done; nothing matched this one-task model.

## Credit
None. This is new code.

## Test
On the iPad log, a child that fails late prints `[Wine child] BOOT FAILED at stage '<stage>'` and then `[child-boot-fail] ml-erE041 boot failed at '<stage>' after the server knew the process: ending it as an exit so its parent's CreateProcess returns`. The next lines should be `[exit-route] ml1310 child boot failed: status -1073741502, ending this pseudo-process`, `process_exit_wrapper(...): closing child fd_socket=` and `[Wine child thread] child exited with code`. The parent should not hang: CreateProcess returns, or the launcher shows its own error. A `[srv-kill] process_poll_event` line for that pid should appear.

## Needs rebuild of
ntdll-unix
