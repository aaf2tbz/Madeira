# child-boot-fail-exit: review

## Self-review
- What I read: process_ios.c:930-1110 (the child thread entry, spawn_process), :3070-3135 (the parent's wait); loader_ios.c:3795-3830, 4030-4145, 4225-4252 (stages, CHILD_BOOT_FAIL); server_ios.c:200-235, 330-380, 6429-6566 (socket table, process_exit_wrapper, ios_unix_fatal_exit), 7475-7549 (server_init_process_child); wine/server/process.c:826-840, 1037-1062.
- ios_child_boot_unlock (loader_ios.c:3753-3759) is idempotent. The old failure path already called it twice: once in CHILD_BOOT_FAIL and once at process_ios.c:1001-1003.
- The madeira-bcd block is unchanged. The new code goes after it, and it runs only while `args->socketfd != -1`, so a stage the block already handled is skipped.
- If registration itself failed (the table is full), ios_unix_fatal_exit finds no socket of its own and calls plain exit(). That longjmps to the same setjmp, so the result is the old behaviour plus one `[exit-route]` line.
- The global `peb` stays as the child's PEB after a failed boot (loader_ios.c:4033-4242). That was already true before this patch and is not changed here.
- Applies cleanly: yes. On pristine 0.2.180: patch -p1 --dry-run, no offsets. On top of batch 1 + batch 2 (the all2 tree): offset 29 lines, no fuzz. Together with thread-count-per-process, boot-thread-end and out3/stuck-store-own-loop: all apply.
- Host check: I copied the helper and the new block verbatim into a stub harness (scratchpad/host-e041/h.c). gcc -Wall and clang -fsyntax-only -Wall are clean. Runs: a late stage calls ios_unix_fatal_exit(0xC0000142); virtual_alloc_thread_data closes the socket; a socket the bcd block already closed is left alone. With MADEIRA_CHILD_FAIL_EXIT=0, nothing is called (the harness assert fires, as expected). Not checked: the full file for iOS (no SDK here), and behaviour on a device.

Laptop compile: pending

Second review: pending
