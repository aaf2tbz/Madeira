# RESULT: pp-unix-fixes

Checked on the Linux laptop against 0.2.180-og.

## Compile
Applies with `patch -p1` at the root. Overlap: applies after bo3-stp-sd-emul, oversize-reserve-min-mb, fh6-keep-jit-regs and pool-reserve (offsets only, up to 96 lines), and those three still apply after it: no clash. Not compiled (Wine unix needs a configured build).

## Review: PASS WITH NOTES (per fix)
- PP_FIX_ON: one copy per file (4), GNU statement expression with a static per call site, getenv read once; `MADEIRA_PP_OFF=all` or a comma list. Fine.
- x18-xzr: PASS. Only MOV xzr,x18 (0xAA0003E0 mask with rm 18, rt 31) becomes a NOP; nothing else in the patcher changes.
- jit-exhaust: PASS WITH NOTE. ON for every game: a section whose mprotect_exec fails with ENOMEM now fails the whole image map (STATUS_NO_MEMORY) instead of leaving it read-only. Relies on errno being from that call (mprotect_exec returning non-zero sets it, presumably).
- atomic-wnr: PASS. ESR EC 0x24/0x25 with WnR set and CM clear marks the fault as a write.
- lrcpc2: PASS. Encoding mask matches LDAPUR/STLUR (size 011001 opc 0 imm9 00); unallocated size/opc pairs refused; loads use the existing LDUR extend helper; STLUR stores rbytes from the register; no writeback.
- jit-alias-release: PASS WITH NOTE. Takes ios_pool_lock while virtual_mutex is held (as the comment says); I found no path that takes them in the other order, but that is a read, not proof. Remainder entries are written before the old one is retired.
- wr-strip-skip: PASS. Only skips the region query for reads.
- queue-mask: PASS. iOS only (#ifdef WINE_IOS), poll_events 0 so the masks are stored; the non-iOS line is unchanged.
- fd-flags: PASS. Keeps existing status flags (O_APPEND) when adding O_NONBLOCK; falls back to the old call if F_GETFL fails.
- All default ON.

## Re-check 2026-11-28T17:30Z: 9th fix va-ceiling (c71ef95)
- Applies (git apply --check on 0.2.180-og), and in order after bo3-stp-sd-emul, msvcr-mixed-builtin, pool-reserve etc. in the all-fixes test (offsets only).
- va-ceiling: PASS WITH NOTE. With the fix ON (default), get_host_addr_space_limit returns the kernel's max_address whenever it is >= 4 GB, also when it is BELOW the walk (before: only when above). The small-map-end probe above it still returns first when it applies. Note: the [va-limit] ml749 log line was not changed, so when kernel < walk it still prints "keeping walk" while the kernel value is used: misleading in logs.
- Off: MADEIRA_PP_OFF = va-ceiling (or all). Not compiled.

## Correction 2026-11-28T18:00Z: queue-mask is not needed
Agree with the engine review: skip the queue-mask hunk (message_ios.c). 0.2.180's server (build/wineserver/queue_ios.c:3189, DECL_HANDLER(set_queue_mask)) already stores wake_mask/changed_mask when the queue has no fd (it only skips the fd part), so the bug the hunk works around is already fixed there. The hunk still applies (it is harmless), which is why I missed it.


## Wine PE compile (2026-11-29T04:36Z, laptop)
Syntax-only compile with llvm-mingw clang (Wine's own headers, widl-generated COM headers; script ~/madeira-laptop-tools/pe.sh), each file before and after the patch on 0.2.180-og.
OUT: every file is iOS unix code (build/ntdll-unix, build/win32u-unix, build/wineserver); no PE parts. Those need the Mac's wine/build-macos config.h, so not compiled here.


## Host test follow-ups (2026-11-29T05:56Z, laptop)
The apply-all test showed these tests going stale with this fix (they assert the old text or copy code without the new symbol). Test-only patches, `patch -p1` from the Madeira root, each passes (exit 0) on the apply-all tree: tests-check-native-unaligned.patch, tests-check-sc-render-handler.patch, tests-check-x64-image-nocopy.patch. App code unchanged.
Side note (not a failure): the new Playport STLUR block in ios_emulate_store_rel can never run: the ml1231 check just above it already matches STLUR (opc 0). Duplicate code, harmless.
