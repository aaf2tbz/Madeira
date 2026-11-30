ow2-tbs-x64-test: TEST FILE ONLY, does NOT ship, not in 182.

tbs.dll built as a plain x86_64-windows PE (IMAGE_FILE_MACHINE_AMD64, no ARM64EC / FFS thunks)
from Wine dlls/tbs of the laptop's 0.2.181 tree (clean 0.2.180 + apply-all-0.2.181), with
llvm-mingw 20260421 (x86_64-w64-mingw32), Wine's own configure + winegcc
(--enable-archs=x86_64), then llvm-strip. Exports: the same 21 names as the shipped
app/Madeira/arm64ec-windows/tbs.dll. Imports: kernel32.dll, ntdll.dll, ucrtbase.dll.

A/B test for one Overwatch 2 run: copy tbs.dll into the iPad prefix's
drive_c/windows/sysx64/ (replacing the link there), run, then put the old link back
(any later session relinks the farms anyway). Check tbs.dll.sha256 first.
