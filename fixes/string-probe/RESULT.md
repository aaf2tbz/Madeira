# RESULT: string-probe

Checked on the Linux laptop against 0.2.180-og.

## Compile: PASS
Applies cleanly to 0.2.180 (patch -p1 at the root). wine/dlls/kernelbase/loader.c and file.c compiled syntax-only with x86_64-w64-mingw32-clang (-D__WINESRC__ -D_KERNELBASE_, Wine's msvcrt headers; the COM headers file.c needs (objidlbase.h, unknwn.h, wtypes.h ...) generated from wine/include/*.idl with widl): no errors and no warnings, before and after. (i386/arm64ec not separately built; the code has nothing arch-specific.)

## Review (independent): PASS
- Log only: hex + printable text of the first 40 bytes, 40 lines per process in total, for LoadLibraryExA's name, GetModuleFileNameA's result (only when it fit: len < size) and GetSystemDirectoryA's (ret < count). NULL strings skipped. Nothing returned or written changes.
- Visible in player builds: the ERR is in loader.c (channel `module`); the app's default WINEDEBUG is `err+all,err-virtual,fixme-d3dcompiler` (WineProcessBridge.m:2088), so err:module shows (only err:virtual is hidden). MADEIRA_QUIET does not touch it.
- Switch read once with GetEnvironmentVariableA + InterlockedCompareExchange (thread-safe); MADEIRA_STRING_PROBE = 0 (any value starting with 0) turns it off. GetEnvironmentVariableA does not call back into these functions, so no recursion.
- madeira_strprobe_a is a non-static helper shared by the two kernelbase files (extern in file.c); not exported in the .spec: fine.
- Nit: the counter keeps counting after 40 (harmless).
