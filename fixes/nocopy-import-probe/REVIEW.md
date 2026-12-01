# REVIEW: nocopy-import-probe (Dec 1)

The laptop wrote it. A separate reviewer did a read-only pass, and the laptop fixed what it found.

| # | finding | done |
|---|---|---|
| 1 | "UNRESOLVED" could never fire. A missing export becomes allocate_stub's stub, which lies outside every module, and the probe dropped such slots silently. | **Fixed**: a new kind `NO-MODULE` with a count in the summary. UNRESOLVED is kept, for a slot left at its ILT value. |
| 2 | The section lookup used max(VirtualSize, SizeOfRawData); the mapper uses VirtualSize, or SizeOfRawData only when VirtualSize is 0. | **Fixed**: same rule as the mapper. |
| 3 | The 8-byte read of a data-import target had no fault guard. A section without read access, or a page the NOCOPY mapping changed, would crash the process. | **Fixed**: the read is in `__TRY / __EXCEPT_PAGE_FAULT`; a fault logs `DATA-FAULT`. |
| 4 | MSVCP140 exports data that starts at 0 and is filled in lazily (std::locale::id and similar), so a healthy run also shows DATA-ZERO lines. | README: run once with NOCOPY and once without, and compare. |
| 5 | One snapshot before DllMain; the crash may come later. | README notes it. A later write-watch is the follow-up if needed. |
| 6 | Data in RWX or packed sections is skipped (the executable-section filter). | Noted; MSVCP140's data sections are not executable. |
| - | PE walk (termination, ILT vs IAT, ordinals, bound imports, no-ILT descriptors), the timing (MSVCP140's DllMain runs first through walk_node_dependencies), no locking issue (the loader lock is held and LdrFindEntryForAddress takes no lock), two debugstr_w calls in one ERR, and off = no change (x86_64/i686 get an empty inline) | OK |

**Compile:** llvm-mingw syntax compile of loader.c for arm64ec, x86_64 and i686: 0 errors, warning set identical to the base (2 / 1 / 1).

**Verdict:** PASS WITH NOTES (log only, off by default).
