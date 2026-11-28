# RESULT: dxmt-fork-picks-2

Checked on the Linux laptop against 0.2.180-og.

## Compile: FAIL (listener-races)
winemetal_unix.c compiled syntax-only with clang -target arm64-apple-ios18.0, the iOS 27.1 SDK and build/dxmt-ios/build.sh's flags (-fblocks -O2 -x objective-c + its include dirs), each patch alone on 0.2.180:
- dxmt-listener-races.patch: **ERROR** `winemetal_unix.c:6103: call to undeclared function 'NtSetEvent'` (C99: implicit declarations are an error in this clang, and the build does not pass -Wno-implicit-function-declaration for this file). The patch renames the old functions to *_legacy but moves `extern NTSTATUS NtSetEvent(void *handle, void *prev_state);` below them, into the new block; _MTLSharedEvent_setWin32EventAtValue_legacy uses it first. Fix: keep the extern above the legacy functions (or forward-declare it at the top). The build stops on this file (with build-fail-stop it stops loudly).
- dxmt-create-drain.patch: no errors, same 5 old warnings.
- dxmt-zero-init-infos.patch: its 17 C++ files are PE side: all compile syntax-only with arm64ec clang++, no warnings.
All three apply (offsets only) with each other and with the other DXMT branches (dxmt-icey-bg-map-nocopy, dxmt-d3d11-tex-trace, dxmt-enqueue-setevent, repo-backbuffer-probe-v2, pp-gfx dxmt 0001, dxmt-keep-unabsorbed-clear).

## Review
- listener-races: FAIL until the declaration is fixed. Design looks right otherwise: refcount (owner, start thread, each pending notification), mutex+cond around run_loop/stop_requested, destroy never waits for the start thread. Old and new structs are chosen once per process by MADEIRA_DXMT_LISTENER_SAFE.
- create-drain: PASS. Retain/release: every wrapped function returns its object from a new*/create* call (+1, owned), so draining the pool cannot free it. Every NSError passed out through ret_error is retained (newLibrary, newComputePipelineState, newRenderPipelineState (the one fixed here), newMeshRenderPipelineState, newFunctionWithConstants, newBinaryArchive, newTileRenderPipelineState, newResidencySet, newLibraryWithSource; the remote-Metal errorWithDomain ones too). newTimestampBuffer's error stays local. The file is manual reference counting (it already uses [x retain]), so the added retain is legal. Returning from inside @autoreleasepool drains correctly. Off MADEIRA_DXMT_CREATE_DRAIN=0.
- zero-init: PASS (value-initialised structs only).
