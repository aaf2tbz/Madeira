# RESULT: engine-review-batch3

Checked on the Linux laptop against 0.2.180-og.

## All four batches together
Tree: pristine 0.2.180 + batch 1 (12) + batch 2 (16, CHECK order) + batch 3 (25, BATCH3-INDEX order) + batch 4 (29, alphabetical; playport-strip-orig 0001-0004 with `git apply` in FEX/) + batch 5. All 83 apply: no rejects, no fuzz, no stray .orig files in FEX.

## Compile
- FEX: PASS. With cmake/ninja/llvm-mingw on the laptop, using build/fex-arm64ec/build.sh's and build/fex-wow64/build.sh's own cmake flags: **libarm64ecfex.dll (6,029,312 bytes) and libwow64fex.dll both build** (full link). Only pre-existing warnings (X23/X28 in Module.S, deprecated volatile ++ at Core.cpp:2849/2887, unused OpIdx JIT.cpp:1249, unused EventName AllocWatch.cpp:74: all on lines unchanged from 0.2.180).
- App: whole-app swiftc typecheck: only the old Squeeze iOS 17.5 error.
- DXMT PE side (d3d11_context_def/imm, d3d11_device, d3d9_device, d3d9_volume_texture, dxmt_context, dxmt_presenter, d3d9shim_arena/main/object), madeira_d3d12.c, and winemetal_unix.c (iOS SDK): same warnings as unpatched, no errors.
- Scripts: bash -n PASS on all 14 changed shell scripts; .github/workflows/build.yml parses (PyYAML).
- NOT compiled (missing pieces, not failures): build/ntdll-unix, win32u-unix, wineserver iOS sources (need the Mac's wine/build-macos/include/config.h); wine PE dlls loader.c, signal_arm64ec.c, rpcrt4, dbghelp, wine/server (configured Wine needed); hlsl.y (bison); madeira-d3d12 unix madeira_ags.cpp / madeira_ir_unix.mm (need the LLVM build and Metal shader converter headers); madeira-jit.js (no node).
- Host tests: NOT RUN. The full 405-test run (base vs patched) was stopped by the session for low memory before the patched tree started; I did not restart it. The writers' fixture notes (batch-1 six, batch-3 "21 env-related", batch-4 four) are therefore unconfirmed here.

## Review (batch 3, flagged items read)
- thread-count-per-process: read. A per-pseudo-process nb_threads slot (`#define nb_threads (*ios_nb_threads_cur())` in thread_ios.c), boot thread = 1, threads of an orphan process count from 0x40000000 so they never reach 0 (never end the session). Off MADEIRA_THREAD_COUNT_PER_PROC=0. Process-end path change: device test needed, as flagged. Not compiled (ntdll).
- d3d12-resize-buffers: read. ResizeBuffers with live back-buffer refs now REFUSES with DXGI_ERROR_INVALID_CALL and keeps the buffers (logs 16 then every 100th); off MADEIRA_D3D12_RESIZE_REFS_FAIL=0. GetFullscreenState returns a cached output (off MADEIRA_D3D12_FS_OUTPUT=0), released with the swap chain. Compiles. Device test needed (a game that ignores the error and keeps drawing).
- boot-thread-end, render-pass-emul, rtv-format-view: compiled where possible, device tests needed (not read line by line here).
- wow64-jit-inval: default OFF (MADEIRA_WOW_JIT_INVAL=1); in the wow64fex.dll that builds.
- ~25 new env keys: regenerate ConfigCatalog ON THE MAC (Linux regeneration is incomplete: 395 of 1199 entries).
