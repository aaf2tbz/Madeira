# RESULT: engine-review-batch1

Checked on the Linux laptop against 0.2.180-og.

## All 12 together
On a pristine copy of 0.2.180, in CHECK.md's order (build-fail-stop, fex-apply-check, rwx-fail-honest, switch-parse-fixes, diag-quiet-defaults, pool-grace-no-sleep-locked, slot-reuse, exe-window-blocker-log, ec-thread-term-keep, wow64-hot-smc-check, d3d9-texmem-full, dxmt-keep-unabsorbed-clear): all apply with `patch -p1`, no fuzz, no rejects.
Compiled here: whole-app swiftc typecheck (only the old Squeeze iOS 17.5 error); DXMT d3d9_device.cpp and dxmt_context.cpp and madeira_d3d12.c syntax-only with arm64ec clang (same warnings as unpatched, no errors).
NOT compiled: build/ntdll-unix/*_ios.c (needs wine/build-macos/include/config.h from a Mac configure; not on the laptop) and FEX (generated headers missing). For those I checked by reading that every function, variable and macro the patches use exists in the tree.
Note for anyone repeating this on Linux: do NOT regenerate ConfigCatalog.generated.swift here; gen-config-catalog.py on Linux wrote only 395 of 1199 entries and broke check-game-recommendations. I restored the shipped catalog.

## build-fail-stop — Compile: PASS (tested). Review: PASS
Tested with a fake xcrun (compiles nothing, fails on a chosen file) on the real build/ntdll-unix/build.sh:
- OLD script: a good build, then a build where virtual_ios.c fails -> exit 0 and libntdll_unix.a SHIPPED with the stale virtual.o. (Bug reproduced.)
- NEW script, same two runs -> exit 1, "(not linking — errors in obj/<name>.err)", no library copied. A clean run -> exit 0, library made.
- No one-file mode exists in the ntdll script (every run compiles everything), so clearing obj/ first is safe there. dxmt-ios keeps its MADEIRA_ONLY partial mode (objects kept then): good. wineserver's base archive is now stamped with a hash of the Wine server sources (rebuilt when different; the app's copy is no longer used as a base). win32u: obj/ cleared. dxmt/win32u/wineserver were bash -n checked, not run.

## fex-apply-check — Compile: PASS (tested). Review: PASS WITH NOTE
Tested on a throwaway FEX git repo with two independent patches, only 0002 in the tree:
- OLD apply.sh: "0001 already applied" (wrong; it is not), nothing applied.
- NEW apply.sh: "applied 0001", "0002 already applied". A patch that fits nowhere -> "is not applied and does not apply", exit 1.
- Two patches with the same number (identical content): the build stops (exit 1), but the message blames the first one ("not applied and does not apply") instead of saying "number used twice". A duplicate-number check up front (my 18:10 FROM-LAPTOP diff) would say it plainly. The renumbering of the queued FEX patches (0005-0008 -> 0028-0031) is a queue change I could not test (those branches are not rebased yet).

## pool-grace-no-sleep-locked — Compile: not possible here. Review: PASS
Only the five pool allocations inside mprotect_exec/the image path go through the new _vm wrapper (ios_pool_alloc_range is ios_pool_alloc_range_tagged(..., 0), so the swap keeps behaviour). Under virtual_mutex a grace wait is capped at 2 steps (200 ms) and the request falls back; the bump-short case keeps the full wait. Off: MADEIRA_POOL_GRACE_SKIP_LOCKED=0 (BATCH-README says MADEIRA_POOL_GRACE_WAIT=1: the README is out of date). The log counter is not thread-safe (log only).

## exe-window-blocker-log — Compile: PASS (typecheck). Review: PASS
Log only, on the "could NOT widen" path. %lu with Int is fine on 64-bit.

## ec-thread-term-keep — Compile: not possible here (FEX). Review: PASS WITH NOTE
Names checked: ThreadCreationMutex, Threads (macros at Module.cpp:279/285), IosSweepUnregisterThread (:294). For a thread ended by ANOTHER thread on iOS (no real suspend), its FEX state and Threads entry are kept, its sweep slot is dropped; the victim dies at its next server request. Note: that state is leaked for the process's life (each such kill pins its code buffers): fine for occasional kills, watch a game that kills worker threads in a loop. Off: MADEIRA_EC_TERM_KEEP=0, or MADEIRA_REAL_SUSPEND=1.

## wow64-hot-smc-check — Compile: not possible here (FEX). Review: PASS
Adds the WOW64 IsHotSMCCodePage override ARM64EC already has (Module.cpp:1513), converting guest to host with GuestWindow::ToHost (Module.cpp:305/321), against the same InvalidationTracker (:357). 32-bit games with hot SMC pages now get per-instruction checks (slower blocks there, correct code). Off: MADEIRA_WOW_HOT_SMC_CHECK=0.

## FEX compile update 2026-11-28T18:44Z: PASS
The laptop now configures FEX itself (cmake 4.5.1 + ninja 1.13.2 + Linux llvm-mingw 20260421, with build/fex-arm64ec/build.sh's and build/fex-wow64/build.sh's own cmake flags) on the tree with all 12 fixes applied.
- ec-thread-term-keep: Source/Windows/ARM64EC/Module.cpp.obj (arm64ecfex) compiles: no errors, no warnings.
- wow64-hot-smc-check: Source/Windows/WOW64/Module.cpp.obj (wow64fex, aarch64-w64-mingw32) compiles: no errors, no warnings.
Not linked. The generated headers the laptop made (ConfigValues.inl, ConfigOptions.inl, IRDefines.inc, IRDefines_Dispatch.inc) are byte-identical to the PC's fex-arm64ec-generated.tar.gz.
