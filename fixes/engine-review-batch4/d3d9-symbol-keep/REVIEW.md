# d3d9-symbol-keep: review

## Self-review
- Read the code at every file:line cited in README.md (pristine scratchpad/src/Madeira).
- Applies cleanly: yes. `patch -p1 --dry-run` passes on pristine 0.2.180 and on scratchpad/all3 (all 53 earlier patches; for files all3 lacks, pristine is the same base).
- Clashes: checked out2/out3/out4 and pending-prs patch headers for the same files: none touches these files (pending-prs upstream-615-ubisoft-split mentions build/wine-i386/build.sh only in a doc line).
- Host check: `bash -n` on the patched build.sh passed. The new block, cut out of the file, was run with `bash -euo pipefail` against a test i386 DLL, host llvm-objdump and llvm-nm 18: it wrote the DLL and a list starting `ImageBase 10000000`. Not run on macOS with llvm-mingw-20260421 (whose bin/ is assumed to have llvm-nm, as llvm-mingw normally ships it: not checked). The 0.2.180 build used build-shims on WSL. I did not check whether they call this script.
- Not compiled for iOS. Not run on a device.

## Laptop compile: pending

## Second review: pending
