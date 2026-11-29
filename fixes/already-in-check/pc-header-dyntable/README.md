# pc-header-dyntable-2 (xcl: C++ exceptions in images xcl maps itself)

Online: Wine bug 54290 ("RtlAddFunctionTable does not work for modules with empty IMAGE_DIRECTORY_ENTRY_EXCEPTION", related, not the same); xcl repo (ivall/xcl main cedf8ce) docs: xcl hooks ntdll!RtlPcToFileHeader on Windows for the same reason (crates/xcl/src/eh.rs). Nothing found on xcl under Wine/FEX/iOS. Wine, FEX, Proton, CrossOver open/merged PR lists for RtlPcToFileHeader: not checked (GitLab/GitHub API blocked from the cloud).

## Base
Written against UPSTREAM wine-11.22 dlls/ntdll/loader.c + unwind.c (raw files from the wine-mirror tag), NOT the Madeira Wine tree (not available in the cloud). Build thread: `git apply --check` on ~/Madeira/wine (madeira/ow2-0.2.92 + 0.2.97 work); expect a clean apply since Madeira is not known to patch RtlPcToFileHeader or the dynamic unwind list (unchecked). NOT COMPILED. Affects the PE ntdll (arm64ec + x86_64 parts; the i386 build is untouched by #ifndef __i386__). Rebuild arm64ec ntdll (build/wine-pe/build-ntdll.sh).

## Why
iPad 0.2.96 run of xcl's own test title (log madeira-log 20:06, Cameron Nov 23): the title crashes on its C++ exceptions check:
`unhandled exception 0xc0000005 in ucrtbase.dll+0x1d74c (read at address 0x64914)` with r12=0x64914, r11=0x703a3e0000 (the title's base, "xcl: loaded xcl_testtitle.exe @ 0x703a3e0000 ... relocated").
Wine's _CxxThrowException (dlls/msvcrt/cpp.c) puts `cxx_rva_base(type)` = RtlPcToFileHeader(ThrowInfo) into ExceptionInformation[3]; the catch code then reads base + RVA. xcl maps the title itself, so it is not on the loader list and RtlPcToFileHeader returns NULL -> base 0 -> read of the bare RVA. CAUSE UNPROVEN: no log line shows RtlPcToFileHeader returning NULL; the address 0x64914 being a title RVA (title size 0x85000, vtable at xcl_testtitle.exe+0x64938) is the evidence. On Windows xcl's hook covers this; here Wine's builtin ucrtbase calls ntdll directly (unproven why the hook misses).

## What it does
RtlPcToFileHeader: when the loader list has no module for pc, look at the dynamic function tables (RtlAddFunctionTable & co). If pc is inside the PE image whose headers sit at a table's base (SizeOfImage), return that base. Tables with no PE header at their base (JIT code: V8, .NET) still give NULL, as on Windows. xcl registers each title's .pdata with base = image base (loader.rs:227), so the title's .rdata is covered. Headers are checked with NtQueryVirtualMemory before reading (no reliance on a page-fault handler).

## Off switch
`env.MADEIRA_PC_HEADER_DYNTABLE = 0` (read once per process). On by default; only changes the answer when Wine would have returned NULL.

## Log
`[pc-header-dyntable] rev=pc-header-dyntable-2 on ...` once, at the first miss; `[pc-header-dyntable] pc X -> image Y` for the first 8 hits.

## Test
xcl test title (iCloud Madeira-xcl, launch args `run game\xcl_testtitle.exe -- --hello`, xcl config with AVX/skip/DXC lines). Expect `[PASS] C++-style exceptions: panic is caught (RtlPcToFileHeader)` and a `[pc-header-dyntable] pc ... -> image 0x...` line. Golden games: any C++ game with exceptions (Battle.net/OW2, BO3) should show no `[pc-header-dyntable] pc` lines (their modules are on the loader list).
