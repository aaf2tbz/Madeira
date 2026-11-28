# REVIEW: dxmt-present-pso-check

## Self-review
- File: `dxmt/src/dxmt/dxmt_presenter.cpp` only. The hunks are:
  - the includes;
  - the switch helper before the constructor;
  - `encodeCommands` (:176-198);
  - `buildRenderPipelineState` (:231-247).
- Applies cleanly: **yes**. `patch -p1 --dry-run` passed on pristine 0.2.180.
- Overlap: no pending-prs patch and no out2 batch-2 patch touches dxmt_presenter.cpp (grepped the `+++` headers).
- Checked by reading:
  - With the switch at "0", the draw path issues exactly the old command sequence in the old order: wait_fences, two fragment textures, fragment bytes, PSO, viewport, draw. The load action stays DontCare.
  - With a null PSO and the switch on, the pass has a Clear load action, `wait_fences`/`update_fences`/`endEncoding` still run, and the drawable is returned as before. The caller (dxmt_context.cpp:1386) is unchanged.
  - `InitializeRenderPassInfo` sets clear_color alpha 1 and rgb 0 (Metal.hpp:1139-1148), so the clear is black.
- Not done on purpose: retrying a failed build every frame. That would rebuild and stall each frame (`frame_presented_.wait` at :134). The next state change rebuilds as before.
- Host check: `clang++ -std=c++20 -fsyntax-only -Wall -DDXMT_PAGE_SIZE=4096` with `-Idxmt/include -Idxmt/include/native/windows -Idxmt/include/native/directx -Idxmt/src -Idxmt/src/util -Idxmt/src/dxmt -Idxmt/src/winemetal -Idxmt/src/airconv -Idxmt/libs`.
  - Patched: 0 errors, 0 warnings, with and without `-DDXMT_MADEIRA=1`. Pristine: also 0.
  - Negative test: a misspelled identifier in the new code was reported, so the code is compiled.
- Not checked: a mingw/iOS build, and runtime behaviour. A real build failure was not provoked.

## Laptop compile: pending

## Second review: pending
