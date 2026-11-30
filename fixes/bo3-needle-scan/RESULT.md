# RESULT: bo3-needle-scan (laptop, 2026-11-30T00:14Z; second review, independent)

**Verdict: PASS WITH NOTES**

Integrated by the laptop per call-site.txt: needle_scan.inc pasted above NtReadFile in wine/dlls/ntdll/unix/file.c, and the call added after the bo3-ring-follow block at done: (inside #ifdef WINE_IOS). As a patch: fixes/bo3-needle-scan/bo3-needle-scan-181.patch (patch -p1 at the root, on 0.2.181).
Compile: iOS clang syntax compile of file.c. The message set is identical before and after; the laptop harness has 3 baseline D_* errors, the same in both.

1. It matches call-site.txt. unix_handle is still open at that point.
2. Off unless MADEIRA_NEEDLE_SCAN is exactly "1". It runs once (CAS on `done`).
3. fcntl(F_GETPATH) on the game's fd, no lseek; a private fd with pread, closed on every path. malloc is 8 MB + 128 (not 106 MB) and NULL is handled. No Windows calls.
4. Bounds, the 128-byte overlap (longest needle 90), FNV-1a 64 and the sign extension are all correct.
5. With `!offset` (current file position) it assumes the buffer starts at offset 0. A read from a non-zero position would report a false DIFFERS. Unproven for BO3.
6. A short pread before EOF breaks the loop and can report IDENTICAL without comparing the rest (unlikely).
7. It blocks the reading thread about 1-3 s per pass. Opt-in, so acceptable.
8. The log text "(MADEIRA_NEEDLE_SCAN = 0 turns it off)" is misleading, since it is off by default.
Catalog: env.MADEIRA_NEEDLE_SCAN (bool, default 0), as call-site.txt says.
