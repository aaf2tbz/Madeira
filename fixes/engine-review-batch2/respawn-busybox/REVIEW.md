# respawn-busybox: review

## Self-review
- Read: process_ios.c:452-459 (child tables), 756-886 (guard), 1987-1993 (call site), LibraryBCD.swift:380-402, gen-config-catalog.py:825, KillList.swift:39-40, pending-prs/respawn-guard/REVIEW.md.
- Overlap: respawn-guard itself is already in 0.2.180 (engine-review-fixes README.md:24). No batch-1 patch touches process_ios.c; I grepped the `+++` lines of all 12. At the time of writing, no other out2 folder had a patch for process_ios.c.
- Applies cleanly: **yes**. `patch -p1 --dry-run` on a fresh copy of the pristine process_ios.c succeeded, and the applied result is byte-identical to b/.
- Host check:
  - I extracted `ios_respawn_is_busybox` and built it with `clang -Wall -Wextra` in a harness (0 warnings in the function), then ran it:
    - `...\LaunchUtils\busybox64.exe`, `\??\E:\x\BusyBox.exe` and `C:/a/busybox` gave 1.
    - `FalloutNVLauncher.exe`, `C:\busybox\game.exe` (directory name only) and `busy.exe` gave 0.
    - With MADEIRA_RESPAWN_BUSYBOX=0, all six gave 0.
  - A whole-file `clang -fsyntax-only` was **not** possible: config.h is missing from the tree. So the file was not syntax-checked as a whole.
- Note: the cached `static int skip` is written without a lock. The race is benign because every writer stores the same value.
- Path used is the new image's path. The busybox check runs only after `ios_respawn_same_path` (:844), so it affects nothing except a busybox exe starting itself.

## Laptop compile: pending

## Second review: pending
