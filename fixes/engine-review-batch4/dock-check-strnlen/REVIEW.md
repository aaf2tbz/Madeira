# dock-check-strnlen: review

## Self-review
- Read the code at every file:line cited in README.md (pristine scratchpad/src/Madeira).
- Applies cleanly: yes. `patch -p1 --dry-run` passes on pristine 0.2.180 and on scratchpad/all3 (all 53 earlier patches; for files all3 lacks, pristine is the same base).
- Clashes: checked out2/out3/out4 and pending-prs patch headers for the same files: none touches these files.
- Host check: `bash -n` passed. Full run on this Linux host with gcc 13 + ASan/UBSan: pristine rc=1, patched rc=0 (output in scratchpad/fix-dock-check-strnlen/patched-run.txt). With clang 18 here the test fails earlier on missing libclang_rt (E386, not this fix). Not run on macOS.
- Not compiled for iOS. Not run on a device.

## Laptop compile: pending

## Second review: pending
