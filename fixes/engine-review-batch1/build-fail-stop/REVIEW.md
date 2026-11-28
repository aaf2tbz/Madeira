# build-fail-stop review

## Self-review
- Read in full: build/ntdll-unix/build.sh, build/ntdll-unix/compile_patched.sh, build/win32u-unix/build.sh, build/dxmt-ios/build.sh, build/wineserver/build.sh (0.2.180 pristine).
- Checked that every object in the ntdll `ar rcs` list (build.sh:321-334) is compiled in the same run: the 22 sources in wine/dlls/ntdll/unix (ls: alpc ... virtual) and the 18 explicit compile_one/compile_unixlib/wg_parser calls. So `rm -f obj/*.o` loses nothing the archive needs.
- grep for `ntdll-unix/obj`, `win32u-unix/obj`, `dxmt-ios/obj`, `wineserver/obj` in *.sh: no other script reads these objects.
- Checked that MADEIRA_CCACHE is absent from the tree, and that MADEIRA_ONLY (dxmt) is kept working.
- Applies cleanly: yes. `patch -p1 --dry-run` on copies of the four pristine scripts reports no fuzz or offset.
- Host check: `bash -n` passes on all four patched scripts.
- Host mock run (ntdll-unix only): a fake `xcrun` that writes a dummy object, or fails for one named source, plus host `ar`.
  - All files compile: exit 0, `Results: 40 succeeded, 0 failed`, 40 archive members.
  - A planted stale `bcrypt_unixlib.o` member is gone after the rerun.
  - virtual_ios.c fails while a previous virtual.o is present: exit 1, `Failed: virtual`, no obj/virtual.o, no obj/libntdll_unix.a, app copy unchanged (same md5).
  - The OLD script with the same failure: exit 0 and `Done!`, and the archive holds the previous run's virtual.o. This shows the bug.
- Not checked: no real iOS compile or link. dxmt, win32u and wineserver were not run, even in a mock (bash -n only). The wineserver base-from-source path and the libtool relink of libdxmt_combined.a were not run. `ar t` output of Apple's ar is assumed to list members one per line; the patch keeps only lines ending in `.o`.

## Laptop compile: pending

## Second review: pending
