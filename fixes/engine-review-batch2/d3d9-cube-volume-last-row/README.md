# d3d9-cube-volume-last-row (engine review E054, marker ml-erE054)

## What
Three Direct3D 9 upload paths copy a sub-rectangle (or sub-box) out of a texture's CPU copy. For the last row they read a whole row pitch, not just the rectangle's own row length. When the rectangle sits against the bottom edge and does not start at the left edge, that read runs `left * bytes-per-pixel` bytes past the end of the level. For the last face, level or slice, this goes past the end of the CPU copy (the mirror) itself. The 2D paths were already fixed: they pass the real row length (`src_row_bytes`). This patch makes the same change in the three places that were missed:
- the cube `UpdateTexture` dirty-rect upload;
- the volume `UpdateTexture` sub-box upload;
- the volume `LockBox`/`UnlockBox` push.

## Why (0.2.180, read)
- `dxmt/src/d3d9/d3d9_device.cpp:1563`: `const uint32_t last_row = (src_row_bytes != 0 && src_row_bytes < src_pitch) ? src_row_bytes : src_pitch;`. With `src_row_bytes` = 0 the last row is read at full pitch. The comment above it (:1553-1559) says that read "walks past the end of the level -- off the mirror allocation entirely".
- Cube: `d3d9_device.cpp:4826` `stageTextureUpload(dst_tex, dst->dxmtTexture(), dst_level, face, origin, size, src_ptr, src_pitch, compressed);`. There is no row length, and `src_ptr` includes `row_off + col_off` (:4822).
- Volume UpdateTexture: `d3d9_device.cpp:4634-4636` passes only `slice_pitch`. Its `src_ptr` is offset by `l * bpp` (:4630-4631).
- Volume unlock: `d3d9_volume_texture.cpp:452-454` passes only `src_slice_pitch`. Its `src` is offset by `col_off` (:438-439).
- Already fixed paths, which pass `D3DFormatRowPitch(format, width)`:
  - `d3d9_surface.cpp:736-739` (surface unlock);
  - `d3d9_device.cpp:4159-4163` (UpdateSurface);
  - `d3d9_device.cpp:4460-4463` (2D UpdateTexture);
  - `d3d9_texture.cpp:552-555`.
- Every other caller uploads whole levels from the level head (`d3d9_device.cpp:4332`, `:4565`, `:4727`, `:5747`), so there is nothing after the last row to over-read.
- Compressed cube rects are block-aligned (`d3d9_device.cpp:4770-4775`). `D3DFormatRowPitch` gives the block-row bytes for DXTn (`d3d9_format.cpp:284-298`), so the same value is right there too.
- 3Dc (ATI1/ATI2) is unchanged: `stageTextureUpload` sets `src_row_bytes = 0` for the BC4/BC5 fiction itself (`d3d9_device.cpp:1465`).

## Change
- At the three call sites, pass `src_row_bytes = D3DFormatRowPitch(format, size.width)`, as the 2D paths do. The cube call also gets `/*src_slice_pitch=*/0` spelled out.
- The value goes through `d9SubRectRowBytes()` (new, `d3d9_device.cpp`, just inside `namespace dxmt`). It returns the row length, or 0 (the old full-pitch read) when the switch is off.
- `d3d9_volume_texture.cpp` has a one-line declaration of the helper. I did not add it to a header, so no third file is touched.
- No change to `stageTextureUpload` itself.

## Games
- Star Wars Battlefront II Classic, which crashes in d3d9-emulated.dll+0xd5a80 about 74 s in: **unproven, probably not this**. part7b (finding "Cube and volume texture uploads...") notes that these copies call the C runtime's `memcpy`, so an over-read there would more likely fault inside msvcrt/ucrtbase than inside d3d9-emulated.dll. Also, nobody has shown that Battlefront II uses cube or volume sub-rect updates.
- Any D3D9 game that updates a cube-map face or volume sub-rect at a non-zero left edge against the bottom edge could get a random 0xC0000005, or a read of the next level's bytes. This is inferred from the code; no log shows it.

## Off switch
```
env.MADEIRA_D9_SUBRECT_LAST_ROW = 0
```
- 0 = old behaviour (full-pitch last row on these three paths).
- 1, unset or anything else = the default, the new behaviour.
- The key is read once (a static in `d9SubRectRowBytes`).

**ConfigCatalog:** new key `env.MADEIRA_D9_SUBRECT_LAST_ROW` (default 1; 0 = old full-pitch last-row read for cube/volume sub-rect uploads), source `dxmt/src/d3d9/d3d9_device.cpp`.

## Online
Nothing found.
- Web search (dxmt/dxvk UpdateTexture cube volume row pitch out of bounds; Battlefront II classic d3d9 cube volume crash): nothing relevant. DXVK UpdateTexture fixes such as https://github.com/doitsujin/dxvk/commit/c12cd19 do not cover this.
- Upstream https://github.com/3Shain/dxmt and https://github.com/gamesir-labs/dxmt have no D3D9 frontend: `raw.githubusercontent.com/<repo>/HEAD/src/d3d9/d3d9_device.cpp` returned 404 on both on Nov 28 2026. So no upstream fix exists; `src_row_bytes` is Madeira's own.

## Credit
None. No outside code.

## Test (iPad log)
- There is no new log line.
- With a D3D9 game that streams cube or volume textures: no 0xC0000005 whose faulting read is just past a mirror allocation, and no garbage texels on the bottom row of updated cube faces.
- A/B: `env.MADEIRA_D9_SUBRECT_LAST_ROW = 0` must behave exactly as 0.2.180.

## Needs rebuild of
DXMT (d3d9-emulated.dll).
