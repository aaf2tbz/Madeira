# RESULT: dxmt-enqueue-setevent

Checked on the Linux laptop against 0.2.180-og.

## Compile
Applies with `git apply -p1` in dxmt/. d3d11_device.cpp passes a syntax check (arm64ec-w64-mingw32-clang++, -std=c++20, DXMT include dirs) alone and with dxmt-d3d11-tex-trace and repo-backbuffer-probe-v2 also applied. Not a full DXMT build.

## Overlap
None: tex-trace and probe-v2 both still apply after it (tex-trace touches other functions of d3d11_device.cpp and d3d11_context_impl.cpp; probe-v2 only d3d11_swapchain.cpp).

## Review: PASS WITH NOTES
- Flush1(D3D11_CONTEXT_TYPE_ALL, hEvent) is the immediate context's own path: it takes the context mutex, commits pending work, then sets the Win32 event at the current sequence (MTLSharedEvent_setWin32EventAtValue). So the event fires when the work queued so far is done, which matches EnqueueSetEvent. A null event returns E_INVALIDARG.
- Off switch MADEIRA_DXMT_ENQUEUE_SETEVENT = 0 restores E_FAIL (read once).
- Default ON for every DXMT D3D11 game, not only CEF: any game that calls EnqueueSetEvent (some engines use it for frame pacing) now gets a flush and a real event instead of a failure and its fallback. Usually what Windows does, but it can change pacing or timing; watch golden games.
- That this fixes GMod's CEF GPU-process crash is unproven (README).
