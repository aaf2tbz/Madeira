# RESULT: dxmt-icey-bg-map-nocopy

Checked on the Linux laptop against 0.2.180-og.

## Compile: PASS
The patch applies cleanly (no repair needed), also together with dxmt-d3d11-tex-trace, dxmt-enqueue-setevent, repo-backbuffer-probe-v2, pp-gfx dxmt 0001, dxmt-keep-unabsorbed-clear and dxmt-fork-picks-2. d3d11_context_imm.cpp and dxmt_command_queue.cpp: arm64ec clang++ syntax-only, no warnings or errors. winemetal_unix.c: clang -target arm64-apple-ios18.0 with the iOS 27.1 SDK and build/dxmt-ios's flags, syntax-only: no errors, the same 5 old warnings as unpatched.

## Review: PASS WITH NOTES
- bg-commit: only a command-buffer error whose description contains "BackgroundExecutionNotPermitted" is downgraded (frame dropped, device kept); every other error still calls MarkDeviceError. Matching on text is fragile across iOS versions but safe (no match = old behaviour). Off MADEIRA_DXMT_BG_NONFATAL=0.
- d3d11-map: WRITE_DISCARD has already renamed the buffer when the NULL check fails; returning E_OUTOFMEMORY then is fine (the game won't Unmap), but a game that ignores the HRESULT still writes at NULL as before. Off MADEIRA_DXMT_MAP_NULL_FAIL=0 (still logs).
- d11-newbuf: log only.
