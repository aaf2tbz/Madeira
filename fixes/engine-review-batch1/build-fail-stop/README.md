# build-fail-stop (engine review item 1, marker ml-er1)

## What
Four build scripts can put an old object into the library the app links: either the object of a file that just failed to compile, or an object or archive member left over from a source that no longer exists. This patch makes them start from clean objects and stop on a failure:

- **build/ntdll-unix/build.sh**: empties obj/ (`*.o`, `*.err`, `libntdll_unix.a`) before compiling and `exit 1` when any file failed, before the `ar` step. Deleting every .o is safe here: the `ar rcs` list (build.sh:321-334) names only objects that this same run compiles (the 22 files in wine/dlls/ntdll/unix plus the 18 unixlibs and helpers above them). Nothing else reads ntdll-unix/obj/*.o; compile_patched.sh only reads obj/libntdll_unix.a and already refuses to run without it (compile_patched.sh:53-60).
- **build/win32u-unix/build.sh**: already exits 1 on failure (build.sh:159-163) and already makes a fresh archive (:167). The patch only empties obj/*.o and *.err first, because the archive takes `"$OBJ_DIR"/*.o` (:168), so an object from a removed or renamed source would go back in.
- **build/dxmt-ios/build.sh**: already exits 1 on failure (:346-354). The patch (1) empties obj/ first unless `MADEIRA_ONLY` is set, (2) deletes libdxmt_unix.a before `ar rcs`, and (3) rebuilds libdxmt_combined.a from scratch with libtool (the same command the first-build path already uses, :377) when the LLVM archives are on the machine. Without the LLVM archives it keeps the old in-place `ar r`, but first deletes our members that the previous libdxmt_unix.a had and this build does not.
- **build/wineserver/build.sh**: writes a stamp (a sha256 of wine/VERSION, wine/server/*.c and *.h, include/wine/server_protocol.h and build/wineserver/config_ios.h) next to obj/libwineserver.a when it builds the base from source. If the stamp is missing or different, the base archive is deleted and built again from source. The app's copy (app/Madeira/libwineserver.a) is no longer copied in as a base, because nothing records which wine tree it came from. A compile failure already stops this script: compile_one returns 1 (:42-48) and it runs under `set -e` (:2).

Env knobs that already exist are kept as they work today: `MADEIRA_ONLY` (dxmt), `MADEIRA_MOLTENVK`, `MADEIRA_WINE_OPENGL_PATCH`, `MADEIRA_ALLOW_NO_D3D12`, and the wineserver single-file modes (`request|main|mach|unicode`). `MADEIRA_CCACHE` does not exist anywhere in the 0.2.180 tree (grep of the whole tree outside wine/, FEX/ and dxmt/ finds nothing), so this patch does not touch it.

## Why (evidence)
- ntdll-unix/build.sh:12 `mkdir -p "$OBJ_DIR"`, and nothing cleans it. :62-65 a failure only does `echo "FAILED"`, `FAILED=$((FAILED + 1))`. :314 prints `Results: $SUCCEEDED succeeded, $FAILED failed` and goes on to :321 `ar rcs "$OBJ_DIR/libntdll_unix.a" \` and :337 `cp "$OBJ_DIR/libntdll_unix.a" "$APP_LIB"`. `set -e` (:2) does not help, because the compile is the condition of an `if` (:40). Reviewers: part4-signals-arm64ec.md:102-108, part5-process-launch.md:129-135.
- `ar rcs` into an archive that already exists only replaces or adds members; it never removes one. ntdll-unix/build.sh:139-140 says "bcrypt has no unix library any more", so an obj/libntdll_unix.a built before Wine 11.22 still has its bcrypt_unixlib.o member after every later build.
- dxmt-ios/build.sh:358 `xcrun -sdk iphoneos ar rcs "$OUT_LIB" "$OBJ_DIR"/*.o` (existing archive, no delete) and :368 `xcrun -sdk iphoneos ar r "$COMBINED" "$OBJ_DIR"/*.o` ("Replace our members in place", :364). Reviewer: part7-dxmt.md:194-201.
- dxmt-ios/build.sh:188-197: with `MADEIRA_ALLOW_NO_D3D12=1` the D3D12 objects are not compiled, but old msc_canary.o / madeira_ir_unix.o from an earlier build stayed in obj/ and went into the archive. After this patch they do not.
- wineserver/build.sh:126-128 `if [ ! -f "$OBJ_DIR/libwineserver.a" ]; then if [ -f "$APP_LIB" ]; then cp "$APP_LIB" "$OBJ_DIR/libwineserver.a"`. There is no version check, and pending-prs/wine-11.22/README.md:17 asks for a manual "delete both libwineserver.a copies first". Reviewer: part6-wineserver-win32u.md:148-156.
- win32u-unix/build.sh:168 `ar rcs "$OBJ_DIR/libwin32u_unix.a" "$OBJ_DIR"/*.o` with no clean of obj/ (part6-wineserver-win32u.md:151).

## Games
None directly. This protects every game from a build that claims a fix it does not contain, or that mixes old and new objects. That any shipped build was affected is unproven: no build log was read that shows a failed file.

## Off switch
None (build scripts only; FIX-BRIEF rule 3). To get the old behaviour, revert the patch.

## Behaviour changes for the person building
- Every ntdll-unix and win32u-unix build is a full rebuild (they already compiled every file on each run, so the compile time is the same).
- The first wineserver build after this patch rebuilds the base archive from source (there is no stamp yet), and so does any later build after a change to the wine server sources or headers. The from-source path is the existing one at wineserver/build.sh:129-144. It has not been compiled here.
- On a machine with toolchains/llvm-ios-build/lib/libLLVM*.a, every dxmt build relinks libdxmt_combined.a with libtool (about 79 MB, dxmt-ios/README.md:13) instead of updating it in place. That takes longer.
- `MADEIRA_ONLY=<name>` (dxmt) still builds on top of the previous objects, as before. It is a developer shortcut, and stale objects can still remain in that mode.

## Online
Nothing specific found. `ar` documents that `r` only replaces or adds members (https://man.archlinux.org/man/ar.1.en). No upstream Wine or DXMT build script is involved.

## Credit
None.

## Test
On the laptop, not the iPad:
1. Add `#error ml-er1 test` to build/ntdll-unix/virtual_ios.c and run build/ntdll-unix/build.sh. Expected: `Failed: virtual`, `(not linking — errors in .../obj/<name>.err)`, exit status 1, and app/Madeira/libntdll_unix.a unchanged. Remove the line again.
2. A normal run: `Results: 40 succeeded, 0 failed` and `Done!` (40 is the count in the host mock below; check that it matches).
3. wineserver: the first run prints `=== wineserver base archive is not from this wine tree: rebuilding it ===` (or builds from source on a clean obj/). A second run does not.
4. dxmt: `=== Rebuilding libdxmt_combined.a ===` when the LLVM libs are present.

## Needs rebuild of
ntdll-unix, win32u-unix, wineserver, DXMT (build scripts only; the runtime code is not changed).

## Clash with other pending-prs
pipe-census, sock-census, stored-acl (wineserver/build.sh), upstream-615-ubisoft-split 0016 and wine-11.22 (ntdll-unix/build.sh) touch these files. Their content is already in 0.2.180 (wineserver/build.sh:100-115; ntdll-unix/build.sh:139-140 and 171-199), and this patch applies cleanly on 0.2.180. No other queued folder edits these four scripts.
