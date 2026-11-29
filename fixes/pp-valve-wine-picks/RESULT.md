# RESULT: pp-valve-wine-picks

Checked on the Linux laptop against 0.2.180-og.

## Compile
All 6 apply in order with `patch -p1` in wine/ (0001 offset 3; 0004 offset 231 but every hunk lands in heap_acquire_bin_group / heap_release_bin_group and struct bin, as meant). Not compiled.

## Review: PASS WITH NOTES (per patch)
- 0001 msi Halo MCC HACK: INERT in Madeira. It only acts when STEAM_COMPAT_APP_ID = 976730, a Proton variable; nothing in our app, build or dock sets it. To help Halo it needs Madeira to set that variable (or a different key).
- 0002 dwrite emoji range: PASS (data line). Only matters if a Noto Emoji font is present.
- 0003 gdi32 font linking for missing glyphs: PASS. One extra NtGdiGetGlyphIndicesW per shaped run with an hdc (small cost on text-heavy games).
- 0004 ntdll LFH keep more groups: PASS WITH NOTE. Keeps up to the peak number of groups per bin alive instead of 64; less churn, more memory held, which matters under iOS memory limits.
- 0005 user32 kernel_callback_table[256]: PASS (more room, C_ASSERT added).
- 0006 kernelbase webservices.dll: PASS (narrow HACK for one name).
- No run-time off switches (stock Wine code), as REVIEW says.


## Wine PE compile (2026-11-29T04:36Z, laptop)
Syntax-only compile with llvm-mingw clang (Wine's own headers, widl-generated COM headers; script ~/madeira-laptop-tools/pe.sh), each file before and after the patch on 0.2.180-og.
IN: all 6 apply (0001 offset 3, 0004 offset 231). Compile on x86_64, arm64ec, i686, no errors, no new warnings: msi/package.c, dwrite/analyzer.c, gdi32/text.c, ntdll/heap.c, user32/user_main.c, kernelbase/loader.c.
