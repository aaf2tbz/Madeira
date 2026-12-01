# RESULT: jit-pool-auto-launcher (laptop, Dec 1)
- **Apply: the diff did NOT apply on 183** (Library.swift and LibraryBCD.swift hunks failed). 183's JITPoolAuto.apply changed with auto-fix: it has triedAndOut and writes through Get Help's record (auto-lines-record).
- **The laptop ported it (port184.diff):**
  - The same launcher check, now passed into both write paths (the record path and the old direct path).
  - The "already sets" log line now fits a launcher.
  - Library.swift passes entry.launchRelativePath.
  - Catalog row added in gen-config-catalog.py (env.MADEIRA_JIT_POOL_AUTO_LAUNCHER, default 1).
- **Note:** auto-tune's jit-pool-auto rule (AutoTuneCore.swift:96-101) still lists both lines. That rule is auto, never offered (pick skips auto rules); it only judges the trial. Taking the lines out removes the recorded block, which for a launcher is pool-split only. OK.
- **Compile: NOT DONE YET.** The typecheck was stopped (low memory); waiting for the OK.
- Not added to 184 until it compiles. It needs a review of the port (the code moved).
