# Self-review
- Applies cleanly with `patch -p1 --dry-run` on pristine 0.2.180 (scratchpad/src/Madeira) and on scratchpad/all3 (all 53 earlier patches applied): yes, both, no fuzz.
- The hunk is only in the `#ifdef WINE_IOS` branch of fatal_error (loader_ios.c:146-161); not in a madeira-bcd block.
- `ios_unix_fatal_exit` is defined non-static under WINE_IOS in server_ios.c:6549-6550 and is already called the same way (local extern) from process_ios.c, virtual_ios.c and signal_arm64_ios.c in the all3 tree; it is noreturn, so fatal_error stays noreturn; the trailing pthread_exit is kept for the "0" path.
- Not checked: that process_exit_wrapper is safe on every early caller (for example before the server connection the route takes plain exit(), per server_ios.c ios_unix_fatal_exit; that branch was read, not run). The exit status reported to the app for the session case is 1; the WoW64 block additionally calls wine_launched_process_did_exit, this patch does not.
- Host check: the patched fatal_error function was extracted with stubs (os_log_error no-op, ios_unix_fatal_exit stub) and compiled with clang -Wall -Wextra (no warnings in the function), then run: default prints the FATAL line and calls the route; MADEIRA_LOADER_FATAL_EXIT=0 prints the line and ends with pthread_exit. The full loader_ios.c was not compiled (needs the iOS SDK).

Laptop compile: pending

Second review: pending
