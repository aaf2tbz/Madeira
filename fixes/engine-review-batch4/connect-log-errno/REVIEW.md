# connect-log-errno: review

## Self-review
- Read: server_ios.c:55-70, 5960-6025; grep of `{public}` in server_ios.c, env_ios.c, loader_ios.c (results in README).
- Applies cleanly: yes. `patch -p1 --dry-run` on pristine 0.2.180: no offset. On scratchpad/all3: offset +210 lines, no fuzz.
- Host check: the wine_log_write definition (server_ios.c:60-70) and the two changed calls in a stub file, `clang -fsyntax-only -Wall -Wformat`: old lines give 2 -Wformat warnings ("public format specifier annotation outside of os_log()"), new lines give none.
- Not checked: an iOS build, a device run, the exact iOS libc output for `%{`.

## Laptop compile: pending

## Second review: pending
