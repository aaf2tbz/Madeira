# ods-log-safe-read (engine review E255, marker ml-erE255)

Patch: `ods-log-safe-read.patch`, against pristine 0.2.180. Apply with `patch -p1` from the Madeira root. File: `build/ntdll-unix/signal_arm64_ios.c` (ios_log_guest_exception).

## What
For the first 80 exceptions per session, the `[exc-disp]` logger prints the string of a DBG_PRINTEXCEPTION_C (OutputDebugStringA) or DBG_PRINTEXCEPTION_WIDE_C record. It read the string straight from the guest pointer in `ExceptionInformation[1]`. This code runs in unix ntdll, so a bad pointer faulted inside ntdll (and on the Mach exception thread, per finding E189, a fault there can freeze the app). Windows just delivers such an exception. With this patch the string is first copied with `mach_vm_read_overwrite` (which cannot fault), in pieces that stop at each 4 KB boundary, so a string that runs into an unmapped page prints the mapped part. An unreadable pointer prints `<unreadable 0x...>`. The printed text is otherwise the same (A: at most 512 bytes; W: at most 255 chars, non-ASCII as `?`).

## Why (evidence, 0.2.180 source)
- :9736-9740 `ios_log_guest_exception`, `if (n > 80) return;`.
- :9829-9833 `dprintf(2, "[exc-disp]   OutputDebugStringA: \"%.*s\"\n", ... (const char *)rec->ExceptionInformation[1]);`
- :9834-9843 `const WCHAR *ws = (const WCHAR *)rec->ExceptionInformation[1];` then `ws[i]` in a loop.
- Callers: :9852 `ios_log_guest_exception( "raise", rec, context->Pc );` (setup_raise_exception) and :11077 `ios_log_guest_exception( "dispatch", ... )`.
- The same function already reads guest memory safely elsewhere (:9746-9775 [illegal-insn], :9751 "mach_vm_read_overwrite cannot fault").

## Games
None tied. Anti-debug / DRM code that raises DBG_PRINTEXCEPTION records with bad pointers. Unproven.

## Off switch
```
env.MADEIRA_ODS_SAFE_READ = 0
```
`0` restores the raw reads. Unset or `1` = on (default). Read once, cached.
**ConfigCatalog:** new key MADEIRA_ODS_SAFE_READ (ntdll-unix, default on). Regenerate the catalog.

Online: findings.json online check: none found (Madeira-local code). Not re-searched in this batch.

Credit: none (own code).

## Test (iPad log)
- `[exc-disp]   OutputDebugStringA: "..."` / `OutputDebugStringW: "..."` lines as before for normal strings.
- `[exc-disp]   OutputDebugStringA: <unreadable 0x...> (ml-erE255)` for a bad pointer, and the game goes on (no unix fault at that point).

## Needs rebuild of
ntdll-unix.
