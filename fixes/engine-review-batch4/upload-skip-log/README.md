# upload-skip-log

Engine review 2026-11-28, batch 4, area DXMT. Marker `ml-erE153`.
Apply from the Madeira root: `patch -p1 < upload-skip-log.patch`.

## What
winemetal skips a buffer-to-texture copy, a texture-to-buffer copy or a replaceRegion when the row pitch is smaller than width x bytes-per-pixel, and said nothing. Now it prints a line naming the call site, pixel format, width and pitch: the first 8 skips, then every 256th. The skip itself is unchanged.

## Why
- dxmt/src/winemetal/unix/winemetal_unix.c:1144-1150 (pristine): `return bytes_per_row >= width * bpp;` with no log.
- :2692-2693 `if (!plane && !texture_upload_pitch_ok(dst, ...))` / `break;` (buffer-to-texture), :2730 (texture-to-buffer), :3553-3554 `return STATUS_SUCCESS;` (replaceRegion). A skipped copy leaves the texture empty with no trace.
- After the patch: the log is at :1165-1171, the switch at :1147-1154.

## Games
R.E.P.O., Deep Rock Galactic, Grounded, Elden Ring (black or untextured screens). Unproven: no log can show this today; this line is what would show it. Inferred only.

## Off switch
```
env.MADEIRA_UPLOAD_SKIP_LOG = 0
```

Online: not needed (Madeira-local logging). Nothing searched.

## Credit
none (Madeira code).

## ConfigCatalog
New env key `env.MADEIRA_UPLOAD_SKIP_LOG` (bool, default 1, source dxmt/src/winemetal/unix/winemetal_unix.c): the build thread regenerates ConfigCatalog.

## Test
grep the session log for `ml-erE153`. Each line names `buffer-to-texture copy`, `texture-to-buffer copy` or `replaceRegion`, the MTLPixelFormat number, width and pitch. No lines = no upload was skipped by this check.

## Needs rebuild of
DXMT (winemetal unix side, build/dxmt-ios -> libdxmt_combined.a), then the app.
