# dxvk-x18-fail: review

## Self-review
- Read the code at every file:line cited in README.md (pristine scratchpad/src/Madeira).
- Applies cleanly: yes. `patch -p1 --dry-run` passes on pristine 0.2.180 and on scratchpad/all3 (all 53 earlier patches; for files all3 lacks, pristine is the same base).
- Clashes: checked out2/out3/out4 and pending-prs patch headers for the same files. See the notes below.
- Host check: `bash -n` on the patched script passed. The DXVK build itself was not run (needs llvm-mingw and the DXVK tree).
- Not compiled for iOS. Not run on a device.

## Laptop compile: pending

## Second review: pending

Clash note: pending-prs openal-soft patches mention build/dxvk/build.sh only in a licence-table line, not in the script.
