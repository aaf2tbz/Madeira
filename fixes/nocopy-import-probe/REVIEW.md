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

## Part 2 (unix, ml1245 dry run), Dec 1: independent review, read-only
| # | finding | done |
|---|---|---|
| 1 | With the probe on, every protect on non-image memory scanned up to 4096 pages; misses were not cached and print nothing, so the 64-line cap never stopped it (timing change while probing). | **Fixed**: at most 512 header scans per process. |
| 2 | Off = same behaviour: every return and the binding loop unchanged except counters; the dry run never writes. | OK |
| 3 | Statics written by several threads without a lock: a log line can be wrong or the cap slightly exceeded; reads only, no crash. | Noted |
| 4 | The slot read `val = *p` is the existing code (after the region check); the dry run now also does it for NOCOPY images. | Noted (page readability checked first, as before) |
| 5 | A protect inside a pool copy's range can find the copy's own MZ and log a dry run for it. | Noted, log only |
| - | Scan termination, lock order (runs before virtual_mutex, like ml1245), format strings, static size | OK |

**Verdict (part 2): PASS WITH NOTES** (log only, off by default).
