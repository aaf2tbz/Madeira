# REVIEW: d3d9-cube-volume-last-row

## Self-review
- Files: `dxmt/src/d3d9/d3d9_device.cpp` (3 hunks: helper at :64, volume call at :4634, cube call at :4826) and `dxmt/src/d3d9/d3d9_volume_texture.cpp` (declaration plus the call at :452).
- Applies cleanly: **yes**.
  - `patch -p1 --dry-run` passed on pristine 0.2.180 copies.
  - On top of batch 1 `d3d9-texmem-full.patch`, hunks 2 and 3 apply at offset +13 with no fuzz.
- Overlap check:
  - pending-prs patches touching `d3d9_device.cpp`: d3d9-draw-trace and d3d9-tex-trace (old, `src/d3d9` paths, already in 0.2.180 per the d3d9-texmem-full REVIEW) and engine-review d3d9-texmem-full (:1843-1890). None touch these lines.
  - No pending-prs patch touches `d3d9_volume_texture.cpp`.
  - No out2 batch-2 patch touches either file (checked their `+++` headers).
  - pending-prs `d3d9-*` folders hold traces/specs only. There is no other last-row fix; the existing one is the 0.2.180 `src_row_bytes` (d3d9_device.cpp:1553-1567).
- Checked by reading:
  - The cube rect is block-aligned for DXTn (:4770-4775), so `D3DFormatRowPitch(fmt, width)` equals the block bytes the rect owns per block row.
  - The 3Dc reset in stageTextureUpload (:1465) still drops the value.
  - For volumes, a full-width box with LockPitch > RowPitch (odd width at 1 or 2 bpp) now takes the per-slice loop (:1569-1576) instead of the single memcpy. The staged slice stride is unchanged, and the blit reads only `width` texels per row, so the tail byte left unwritten in staging is never read.
- Host check: `clang++ -std=c++20 -fsyntax-only -ferror-limit=0 -DDXMT_PAGE_SIZE=4096` with the dxmt include dirs (as in d3d9-texmem-full).
  - It cannot be clean on Linux: d3d9_device.cpp gives 76 errors, d3d9_volume_texture.cpp 7, all missing Win32 APIs.
  - The error sets are **identical** for pristine and patched.
  - The edited code is really compiled. Negative test: renaming `d3dFormat()` at both device call sites gave "no member named 'd3dFormatX'" at both lines (MTLD3D9VolumeTexture / MTLD3D9CubeTexture). A wrong comparison in the helper and a bad name in the volume call were also reported.
- Not checked: a mingw/iOS build, and runtime behaviour.

## Laptop compile: pending

## Second review: pending
