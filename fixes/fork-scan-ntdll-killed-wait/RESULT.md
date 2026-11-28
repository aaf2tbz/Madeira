# RESULT: fork-scan-ntdll-killed-wait

Checked on the Linux laptop against 0.2.180-og.

## Compile
Applies cleanly (patch -p1 at the root) to build/ntdll-unix/server_ios.c. Not compiled (ntdll iOS side needs the Mac's wine/build-macos/include/config.h). Uses only names already in the file: ios_defer_section_abort() is defined above (it is already used 3 times: :696, :741, :5310), STATUS_THREAD_IS_TERMINATING.

## Review: PASS
ios_defer_section_abort() returns TRUE only inside an uninterrupted section and with the switch on (it marks the thread to exit when it leaves its sections), so outside a section the old abort_thread runs as before. wait_select_reply returns NTSTATUS values (reply.signaled), so returning STATUS_THREAD_IS_TERMINATING fits its callers. Off: MADEIRA_DEFER_SECTION_ABORT=0 (existing). The stray copy inside fix/dxmt-icey-bg-map-nocopy is identical and ignored.
