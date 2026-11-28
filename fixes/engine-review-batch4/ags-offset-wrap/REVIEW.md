# REVIEW: ags-offset-wrap

## Self-review
- Read madeira_ags.cpp 377-440 (madeira_ags_rewrite pre-scan and rebuild).
- Applies cleanly: yes on pristine 0.2.180 (`patch -p1 --dry-run`). No earlier patch (batch 1-3, all3/, pending-prs/) touches madeira_ags.cpp (grep), so the all3 result is the same as pristine.
- Host check: the whole file was not compiled (no LLVM Bitcode headers here). A standalone clang++ -Wall -Wextra snippet (scratchpad/hc4/ags.cpp) with the old and new check: off=0xfffffffc, len=100 gives old=1 (passes, wraps) and new=0. off=0x5c gives 1/1, and off=0x5d gives 0/0 (same as before for in-range values).
- Not checked: a real build, or running it on a device.

## Laptop compile: pending

## Second review: pending
