# connect-log-errno (engine review 2026-11-28, E317, marker ml-erE317)

## What
Two "[Wine connect]" failure lines in ntdll's server connect used os_log's `%{public}s` with wine_log_write, which is a plain vsnprintf. So the log shows the text `{public}s` and the error string (strerror) is lost. This patch uses `%s` in those two lines.

## Why
- build/ntdll-unix/server_ios.c:60-66: `wine_log_write` is `__attribute__((format(printf, 1, 2)))` and calls `vsnprintf`.
- :5980 `wine_log_write("[Wine connect] socket lstat failed: %{public}s", strerror(errno));`
- :6021 `wine_log_write("[Wine connect] connect failed: %{public}s", strerror(errno));`
- Apple's published Libc vfprintf (stdio/FreeBSD/vfprintf.c, `default: /* "%?" prints ?, unless ? is NUL */`) has no case for `{`, so `%{` prints `{` and the rest of the text follows; the string argument is never used. Not checked on an iOS device.
- clang on the old lines: `warning: using 'public' format specifier annotation outside of os_log()/os_trace() [-Wformat]`.
- Correction to the finding: it counted 11 `{public}` uses (server_ios.c 4, env_ios.c 6, loader_ios.c 1). Only these 2 are wine_log_write; the other 9 (server_ios.c:500, :520; env_ios.c:1111, 1122, 1126, 1130, 1139, 2227; loader_ios.c:154) are os_log/os_log_error calls, where `%{public}s` is right. They are not changed.

## Games
None directly. These lines are the ones that explain a failed connect to the wineserver at launch (the "wineserver crashed" / start-failure family).

## Off switch
None: log text only, no behaviour change.

## Online
Apple Libc source: https://github.com/apple-oss-distributions/Libc/blob/main/stdio/FreeBSD/vfprintf.c (the `default:` case). Nothing else found.

## Test
When a server connect fails, the log line reads e.g. `[Wine connect] connect failed: Connection refused` instead of `[Wine connect] connect failed: {public}s`.

## Needs rebuild of
ntdll-unix.
