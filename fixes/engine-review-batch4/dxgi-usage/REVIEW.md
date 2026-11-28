# dxgi-usage: review

## Self-review
- Read the code at every file:line cited in README.md (pristine scratchpad/src/Madeira).
- Applies cleanly: yes. `patch -p1 --dry-run` passes on pristine 0.2.180 and on scratchpad/all3 (all 53 earlier patches; for files all3 lacks, pristine is the same base).
- Clashes: checked out2/out3/out4 and pending-prs patch headers for the same files: none touches these files.
- Host check: `clang++ -std=c++20 -fsyntax-only` of dxmt/src/d3d11/d3d11_buffer.cpp against the patched header (native include dirs in dxmt/include/native): rc 0, 0 errors, same as pristine. Also a standalone snippet with the function instantiated for D3D11_BUFFER_DESC and D3D11_TEXTURE2D_DESC1: no errors. Not a mingw/ARM64EC build.
- Not compiled for iOS. Not run on a device.

## Laptop compile: pending

## Second review: pending
