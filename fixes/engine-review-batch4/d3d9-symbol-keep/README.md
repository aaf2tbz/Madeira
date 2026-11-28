# d3d9-symbol-keep

Engine review 2026-11-28, batch 4, area DXMT. Marker `ml-erE152`.
Apply from the Madeira root: `patch -p1 < d3d9-symbol-keep.patch`.

## What
After stripping d3d9-emulated.dll into the app farm, the i386 build now also keeps the unstripped DLL and a symbol list (ImageBase, then `llvm-nm -n` addresses) in wine/build-i386/symbols/. These are not in the farm or the IPA. A crash offset like d3d9-emulated.dll+0xd5a80 can then be looked up as ImageBase + 0xd5a80 in the list.

## Why
- build/wine-i386/build.sh:167 (pristine): `"$STRIP" -o "$DEST/d3d9-emulated.dll" build-pe-i386/src/d3d9/d3d9.dll`. Only the stripped copy is kept.
- dxmt/meson.build:103-111 link args have no `-s`, so the meson output still has the COFF symbol table.
- A test DLL linked with `ld.lld -m i386pe` showed `llvm-nm -n` printing ImageBase + RVA (`10001020 T _foo` with ImageBase 10000000).

## Games
Battlefront II (d3d9-emulated.dll+0xd5a80 crash, unsymbolized). Any later D3D9 crash report.

## Off switch
```
none (build-script change; no runtime switch needed). A failed symbol dump only warns.
```

Online: not needed (build change).

## Credit
none.

## ConfigCatalog
no new env key.

## Test
On the build machine: the i386 build prints `== ml-erE152 kept .../d3d9-emulated.unstripped.dll and d3d9-emulated.sym.txt`. The build thread must copy wine/build-i386/symbols/ next to each nightly's build products (this patch does not do that).

## Needs rebuild of
nothing at runtime. Takes effect at the next build/wine-i386/build.sh run with DXMT.
