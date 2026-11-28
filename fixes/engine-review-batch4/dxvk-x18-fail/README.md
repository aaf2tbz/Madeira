# dxvk-x18-fail

Engine review 2026-11-28, batch 4, area DXMT. Marker `ml-erE292`.
Apply from the Madeira root: `patch -p1 < dxvk-x18-fail.patch`.

## What
build/dxvk/build.sh only warned when a DXVK DLL had x18 instructions that the load-time patcher may not rewrite, and left that DLL installed. Now it removes that DLL and exits 1, unless DXVK_ALLOW_X18=1.

## Why
- build/dxvk/build.sh:115-116 (pristine) strips and installs straight into $DEST. :119-124 compute `$odd`. :127-130 `echo "WARNING: x18 instructions the load-time patcher may not rewrite:"` and then carry on.
- docs/DXVK.md:25-26: today every x18 use is a form the patcher rewrites. So the current build should not hit the new exit, but it was not run here.

## Games
none known (DXVK is opt-in, `d3d11 = dxvk`). This is build safety against a DLL that would crash at random.

## Off switch
```
build env `DXVK_ALLOW_X18=1` keeps the old warn-only result (build-script change, no runtime switch).
```

Online: not needed (build check).

## Credit
none.

## ConfigCatalog
no ConfigCatalog key (DXVK_ALLOW_X18 is a build-time variable).

## Test
A DXVK build prints the same per-DLL x18 count. If an odd site shows up, it stops with `error: dxvk-<name>.dll removed from ...`.

## Needs rebuild of
nothing at runtime. Takes effect at the next build/dxvk/build.sh run.
