# thread-count-per-process: review

## Self-review
- What I read: thread_ios.c:80-100, 1890-1935 (spawn_thread), 2218-2290 (abort_thread, abort_process, exit_thread, exit_process); server_ios.c:180-235, 330-380, 6429-6531; virtual_ios.c:5785-5810 (ios_jit_current_peb), 30341-30351 (TEB->Peb of a new thread), 11105-11109 (ios_session_peb); process_ios.c:943-1040.
- grep: `nb_threads` appears only at thread_ios.c:89, 1916, 1920, 2225 and 2286 (all of build/ntdll-unix/*.c). The macro is defined after the static and after the helper, so the helper uses the real static. No header field with that name is included later.
- spawn_thread's increment and its decrement on a failed pthread_create both run on the creator thread, so both hit the same counter.
- The session and threads without a TEB keep the static. Before ios_session_peb is set (virtual_ios.c:30509), every thread uses the static, as before.
- Known limit, shared with every PEB-keyed table here (ios_proc_sockets, the fd cache): if a later child reuses the PEB address of an exited one, a leftover thread of the old process counts against the new one.
- Hunks: thread_ios.c only near line 89. server_ios.c at the struct, after ios_process_exiting_ptr, and in ios_register_proc_socket. These are kept apart from boot-thread-end (abort_thread body, process_exit_wrapper) and from batch 1 slot-reuse.
- Applies cleanly: yes. On pristine: no offsets. On batch 1 + batch 2 (all2): server_ios.c offset 15, no fuzz; thread_ios.c is not touched by any earlier patch. All three of my patches together, plus out3/stuck-store-own-loop: apply.
- Host check: I copied the patched snippets verbatim (server_ios.c table through ios_nb_threads_ptr, ios_register_proc_socket, ios_peb_is_dead; thread_ios.c counter block and abort_thread) into a stub harness (scratchpad/host-e039-e040/harness.c). gcc -Wall and clang -fsyntax-only are clean. Runs: child A's boot thread exiting while its worker lives does not end A; A's last thread does; child B and the session keep their counts; an orphan's count stays high. Not checked: the full iOS compile, and behaviour on a device.

Laptop compile: pending

Second review: pending
