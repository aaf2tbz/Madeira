# REVIEW pc-header-dyntable-1

## Author's check (Nov 24 2026 ~03:20Z)
- Applies: `patch -p1 --dry-run` clean on upstream wine-11.22 loader.c + unwind.c. Not checked on the Madeira tree. Not compiled (no ARM64EC Wine toolchain here).
- Only runs when Wine's own answer is NULL and pc != NULL; with the switch off, one extra load of madeira_pch_mode per miss.
- Lock order: loader_section is released before dynamic_unwind_section is taken; RtlLookupFunctionEntry takes dynamic_unwind_section alone too. No nested locks.
- Reads of foreign memory only after NtQueryVirtualMemory says committed and not NOACCESS/GUARD (race: another thread could free the region in between; same window exists in Wine's own lookups).
- Cost on misses: a walk of the dynamic list; for each table whose pc is above base, up to 2 NtQueryVirtualMemory calls (headers). Programs with many JIT tables (.NET, V8/CEF) pay this on each RtlPcToFileHeader miss. Not measured.
- Cause stays UNPROVEN (see README).

## Independent review
(to do)

## Independent review (2026-11-24 03:16Z)
Reviewer: Claude Code, Claude Opus 5.5 (read-only review; not compiled, not run). Line numbers are in the patched copies /home/user/pch/b/wine/dlls/ntdll/{loader,unwind}.c.

**Verdict: PASS WITH FIXES**

Must fix (small):
1. unwind.c:167 `if (pc < entry->end) { ret = entry->base; break; }` returns the base of ANY dynamic table that covers pc, including JIT tables (V8/CEF, .NET, LuaJIT: RtlAddGrowableFunctionTable / RtlInstallFunctionTableCallback) whose base has no PE header. Windows returns NULL there, and callers treat the result as an HMODULE / image base. That is a behaviour change for normal programs (it can also break the README's "golden games show no `pc ->` lines" expectation for OW2/Battle.net's CEF). The README says the intent is "the PE image whose headers sit at the table's base": require the header check for both cases, e.g. compute `size = madeira_dyn_image_size(entry->base)` first and return the base only when `pc - entry->base < size` (xcl's title has headers at base, loader.rs:92-95, so it loses nothing).

Should fix:
2. Header reads (unwind.c:132-145) rely on a NtQueryVirtualMemory check, then read unguarded: a concurrent VirtualFree/VirtualProtect between check and read crashes the process (with dynamic_unwind_section held) instead of returning NULL. Wine's own RtlImageNtHeader (loader.c:4163) uses __TRY/__EXCEPT_PAGE_FAULT; wine/exception.h is already included in unwind.c. Wrapping the reads in __TRY (or using RtlImageNtHeader + reading SizeOfImage inside a __TRY) is both safer and drops up to 2 syscalls per table per miss done under the lock. Not a blocker: the race needs a program freeing memory still registered as a function table.
3. Put the prototype of madeira_dyntable_image_base in ntdll_misc.h (both files include it) instead of a local `extern` in loader.c:4679, so the definition has a visible prototype (no -Wmissing-declarations warning if enabled) and a signature change cannot silently mismatch.

Checked, no problem found:
- Compile: RTL_CONSTANT_STRING and RtlQueryEnvironmentVariable_U are already used in loader.c (2562, 4192); ERR uses loader.c's `module` channel and unwind.c defines none (no ERR there). IMAGE_NT_HEADERS / IMAGE_NT_OPTIONAL_HDR_MAGIC resolve to the 64-bit forms on x86_64 and arm64ec (_WIN64; 0x20b matches xcl titles); MEMORY_BASIC_INFORMATION, MemoryBasicInformation, NtCurrentProcess come from winternl.h. Interlocked* types match (LONG). Signature `ULONG_PTR f(ULONG_PTR)` matches between the two files.
- #if placement: the new unwind.c code is at file scope inside the file-wide `#ifndef __i386__` (unwind.c:22 .. end), outside the per-arch blocks, so it exists for x86_64, arm64ec, aarch64 and arm; loader.c's `#ifndef __i386__` matches. dynamic_unwind_list/section are in scope (defined above, unwind.c:59-80).
- Locking: loader_section is released before dynamic_unwind_section is taken; the new code takes no other lock and never calls entry->callback while holding it. If a caller already holds loader_section (C++ throw in DllMain), the order loader -> dynamic_unwind already exists in Wine's own exception dispatch (RtlLookupFunctionEntry -> lookup_dynamic_function_table), so no new order. A fault inside the walk would re-enter dynamic_unwind_section on the same thread (recursive CS, no deadlock). RtlQueryEnvironmentVariable_U takes the PEB lock once, on the first miss only.
- Off switch: env read once, at the first miss; only the exact value "0" turns it off ("off"/"false"/"00" leave it on); off costs one load per miss and the result is unchanged. On, it changes only results that were NULL with pc != NULL. Nothing is logged when it is off (fine, maybe note it in the README).
- Fixes the described path (if the cause is right): Wine's _CxxThrowException (msvcrt/cpp.c:919) sets ExceptionInformation[3] = cxx_rva_base(type) = RtlPcToFileHeader(ThrowInfo) (cxx.h:389-392); the catch side reads it (except.c:276 exc_base -> find_catch_handler, except.c:803, 974). ThrowInfo is in the title's .rdata, inside [base, base+SizeOfImage); xcl copies the headers to base (loader.rs:92-95, PAGE_READONLY at loader.rs:209) and registers .pdata with base = image base (loader.rs:224-227, eh.rs:20-24), so the header branch covers it (on x86_64/arm64ec the table's end is only base+last .pdata EndAddress, so .rdata is reached through SizeOfImage, not the code-range branch). dispatch->ImageBase already comes from the dynamic table, so only exc_base was 0, which matches the crash read of a bare RVA. Not covered: an image mapped without an exception directory (loader.rs:223 skips registration) and `throw;` rethrow with type NULL (pc 0, unchanged, as on Windows).
- Plausible reason xcl's Windows hook misses here (not proven): hooks.rs:13-27 detours the address GetProcAddress returns, which under ARM64EC is the x64-facing entry; Wine's builtin ARM64EC ucrtbase calls ntdll's native code directly.

Not checked: compile on the Madeira tree, `git apply` on it, any run. The cause stays unproven until the `[pc-header-dyntable] pc ... -> image` line shows up in the test title's log.

## Fixes after the independent review (author, Nov 24 ~03:25Z) -> pc-header-dyntable-2.patch
- Must-fix 1 DONE: the plain code-range match is gone; a table only counts when its base holds a PE image that covers pc (JIT tables keep returning NULL, like Windows).
- Should-fix 2 DONE: header reads are inside __TRY/__EXCEPT_PAGE_FAULT (the NtQueryVirtualMemory check stays in front).
- Should-fix 3 NOT done on purpose: ntdll_misc.h is heavily patched in Madeira's tree and is not available here, so a hunk there would likely not apply; the local extern stays (signature identical, checked by eye).
- Log rev now pc-header-dyntable-2. `patch -p1 --dry-run` clean on upstream wine-11.22. Still NOT compiled and NOT checked on the Madeira tree.
Verdict after fixes: READY FOR THE BUILD THREAD (compile + git apply --check on ~/Madeira/wine first).

## Second review (Claude API, Nov 28 2026)
Independent pass by claude-opus-5-5 (adaptive thinking) from the patch, README/REVIEW and excerpts of the 0.2.180 source. It had no compiler and no device, so 'unproven' means not shown by the text it saw. Its source excerpts were incomplete for Wine/FEX/build files, so 'applies' claims are replaced by the real `patch --dry-run` result below.
Apply check (patch --dry-run on merged 0.2.180 tree): pc-header-dyntable-2.patch: FAIL: already applied/reversed 
**Likely ALREADY IN 0.2.180** (reverse-apply detected): confirm and drop from the queue.
Verdict: FIX_FIRST; off switch: present.
- process item: The patch was never applied to or compiled against the Madeira Wine tree. Its path prefix probably does not match the 0.2.180 layout, and the excerpt lookup found neither target file.
- process item: There is no config catalog entry for the new env key. Other queued ntdll and FEX switches are required to add one.
- note: Prior review fix 1 (JIT tables returned) is done. The size check is now required for every table: "if (!(size = madeira_dyn_image_size( entry->base ))) continue;" then "if (pc - entry->base < size)". The half-open range is correct, with no off-by-one.
- note: Prior review fix 2 is done. Header reads are wrapped: "__TRY" ... "__EXCEPT_PAGE_FAULT". A fault inside the walk re-enters dynamic_unwind_section on the same thread. Per the prior review this CS is recursive, so it cannot deadlock (unproven on the Madeira tree).
- note: Prior review fix 3 is NOT done. The prototype is still a local extern: "extern ULONG_PTR madeira_dyntable_image_base( ULONG_PTR pc );". Move it to ntdll_misc.h.
- note: The rev tags disagree. Comments say "[pc-header-dyntable-1]" but the log says "rev=pc-header-dyntable-2". Update the comments so log greps match the folder rev.
- note: Default-on behaviour change: any image that is manually mapped with a PE header at a registered table base now gets a non-NULL RtlPcToFileHeader. The guard is "if (!ret && pc && madeira_pch_on())". Windows would not return a base here unless something hooks the call (README: "Windows' RtlPcToFileHeader does not find them either"). Protectors or anti-cheat in BO3/OW2 that manually map code would be
- note: Cost on misses is unmeasured. The patch makes one or more NtQueryVirtualMemory syscalls per table with pc >= base, all while holding dynamic_unwind_section ("RtlEnterCriticalSection( &dynamic_unwind_section );" around the loop). OW2's Battle.net/CEF (V8 growable tables) pays this on every miss. Consider caching bases already found to have no header.
- conflict: No queued patch listed in the visible conflict table touches ntdll loader.c or unwind.c. The listed ntdll patches touch signal_arm64ec.c, signal_arm64_ios.c and virtual_ios.c. The conflict notes are truncated, so no overlap is unproven, not confirmed. Include this patch in the laptop apply-all line-
