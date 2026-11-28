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
