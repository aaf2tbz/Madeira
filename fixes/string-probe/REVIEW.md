# REVIEW string-probe-1 (author's own check, Nov 29) — NEEDS laptop compile + independent second review

Checked by eye on the 0.2.180 sources (no Wine headers/compiler here, so NOT compiled):
- patch -p1 --dry-run applies clean to loader.c and file.c.
- Probe is read-only: reads `name`/`filename`/`path` after the real call; return values untouched.
- Guards: s==NULL skips; GetSystemDirectoryA logs only when ret && ret < count (buffer holds a NUL-terminated string); GetModuleFileNameA logs only when len && filename (the code already writes filename[len]=0 when len < size; if len == size the buffer is not NUL-terminated — the loop reads up to 40 bytes and stops at NUL, so it could read past a size-limited buffer. NIT/RISK: for len >= size I should skip. Reviewer: make the GetModuleFileNameA probe require len < size, or pass size and bound the loop.)
- Env read via GetEnvironmentVariableA once; state/count are static LONG with Interlocked ops. Could GetEnvironmentVariableA run before kernelbase env is ready? The probes are only on LoadLibraryExA/GetModuleFileNameA/GetSystemDirectoryA, which exist after process init; still a reviewer item.
- ERR() with %s of a bounded local buffer; no sprintf (manual hex).
- `madeira_strprobe_a` is non-static in loader.c, extern-declared in file.c (both in kernelbase.dll) — link OK in theory; make it static-free only if kernelbase has a private header (reviewer).
Verdict: bound applied in the patch (len < size required). Still needs laptop compile + independent review.
