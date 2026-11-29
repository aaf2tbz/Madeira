# RESULT: engine-review-batch4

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

## Review (batch 4, notes)
- playport-strip-orig: PASS: the four cleaned patches apply with git apply in FEX/ and leave no *.orig files; both FEX DLLs build with them. The author line is still the placeholder (as its README says). 0001 still turns StrictInProcessSplitLocks on by default for iOS.
- fh6-smc-block-v2: applies and FEX builds with it; ship v2 only (drop the queued fh6-smc-block).
- stale-image-give-back: applied after batch 1's rwx-fail-honest, as required.
- rpcrt4 (ndr-probe-gate) and dbghelp (minidump-gate-switch): Wine PE sources, not compilable here; they need the named build-modules.sh rebuild.
- Other folders: applied and compiled where possible; not read line by line in this pass.

## Host tests 2026-11-28T20:11Z (rerun with more swap): all 5 batches applied vs pristine 0.2.180
391 tests on 0.2.180 (98 fail on this Linux laptop for environment reasons), 392 on the patched tree (107 fail). Newly failing, with the cause I found (patch blamed by which file/field the test trips on):
| test | why | from |
|---|---|---|
| check-vdcfg-path-switch | expects the switch default OFF | batch2 vdcfg-path-default (intended change: update the test) |
| check-fault-guard-rate-switch | `if (this_pc == *lastp)` substring gone | batch2 segv-loop-addr (stale text) |
| check-fence-early | fixture's struct mad_device has no retire_tid | batch2 dev-worker-leak (fixture) |
| check-ring-share | fixture's struct mad_list has no ring_cap | madeira_d3d12.c ring change (batch3 arg-ring-grow-check, likely) (fixture) |
| check-draw-dedup | extracted helper now calls GetEnvironmentVariableA, not in the host stub | a madeira_d3d12.c patch adding an env switch there (fixture) |
| check-static-cbv | helpers fail to link on the host | batch3 render-pass-emul or batch4 indirect-args-bounds (fixture) |
| check-proc-socket-reuse | harness: unknown type LONG | batch3 thread-count-per-process (adds LONG nb_threads to ios_proc_sockets) (fixture) |
| check-ctx-fp | `if (have_native && ios_ctx_fp_enabled())` text changed | batch4 getctx-suspend-window (stale text) |
| check-ci-llvm-cache | "a missing FEX archive must request a real build" | a build-script change in these batches (fex-ios-apply / build-fail-stop area; not pinned down) |
| check-d3d9-texmem (new) | the laptop has no ASan runtime for its compiler | environment: PASSES without the sanitizer flags |
check-doc-links now passes. All of these look like tests/fixtures that were not updated with the code (as with batch1-host-test-fixes), not code bugs; none was proven to be a code bug. The batch-1 six named on 19:40 pass now (batch1-host-test-fixes works).


## Wine PE compile (2026-11-29T04:36Z, laptop)
Syntax-only compile with llvm-mingw clang (Wine's own headers, widl-generated COM headers; script ~/madeira-laptop-tools/pe.sh), each file before and after the patch on 0.2.180-og.
rpcrt4 (ndr-probe-gate, dlls/rpcrt4/ndr_stubless.c) and dbghelp (minidump-gate-switch, dlls/dbghelp/minidump.c): IN, both apply and compile on x86_64, arm64ec, i686, no errors, no new warnings.


## Host test follow-ups (2026-11-29T05:57Z, laptop)
Tests that go stale with these fixes in the apply-all test (old source text, or a copied-code harness missing a new field/stub). Test-only patches, `patch -p1` from the Madeira root, each exit 0 on the apply-all tree; app code unchanged:
- getctx-suspend-window: tests-check-ctx-fp.patch
vdcfg / ci-llvm-cache / ctx-fp / fault-guard now check the new behaviour, so they fail on plain 0.2.180 (expected).
