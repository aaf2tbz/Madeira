# d3d9shim-cs-once: review

## Self-review
- Read the code at every file:line cited in README.md (pristine scratchpad/src/Madeira).
- Applies cleanly: yes. `patch -p1 --dry-run` passes on pristine 0.2.180 and on scratchpad/all3 (all 53 earlier patches; for files all3 lacks, pristine is the same base).
- Clashes: checked out2/out3/out4 and pending-prs patch headers for the same files: none touches these files.
- Host check: No mingw headers on this host, so the shim was not compiled. I ran a host race harness instead (Win32 calls stubbed over pthreads/__sync, InitializeCriticalSection made slow with a 20 ms sleep, 8 threads x 50 rounds): the patched helper gave PASS (1 init per round, 0 early entries), and the old pattern in the same harness gave FAIL (350 early entries). Harness: scratchpad/fix-d3d9shim-cs-once/hc/race.c.
- Not compiled for iOS. Not run on a device.

## Laptop compile: pending

## Second review: pending
