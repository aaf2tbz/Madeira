# rwx-fail-honest: review

## Self-review
- **Patch:** `rwx-fail-honest.patch`. It touches build/ntdll-unix/virtual_ios.c (+62) and app/Madeira/madeira-jit.js (+19 -2). Apply with `patch -p1` from the Madeira root.
- **Applies cleanly:** yes. `patch -p1 --dry-run` against copies of the pristine 0.2.180 files, then a real apply.
- **Stacks:** it applies with switch-parse-fixes and diag-quiet-defaults (same file, different hunks), in that order. pool-grace-no-sleep-locked (ml-er5) and slot-reuse (ml-er3) then dry-run cleanly on top, with offsets only. ml-er5 changes the `ios_pool_alloc_range` call just above these hunks into `ios_pool_alloc_range_vm`. The ledger semantics are the same, so the release helper still matches.
- **pending-prs clash check:** 114 queued patches touch any of these files. Each was dry-run on pristine and on pristine + this patch, and the FAILED / "Reversed" counts were the same for every one. No queued patch touches the anon RWX remap lines or madeira-jit.js.
- **Host checks:**
  - `node --check app/Madeira/madeira-jit.js`: OK.
  - The new C helpers (`ios_rwx_fail_honest`, `ios_pool_unalloc_range`) were extracted with the real `ios_pool_free_put`, compiled with clang -Wall -Wextra on Linux and run, with these results:
    - own range: given back;
    - another PEB's range: kept;
    - big-image slot: kept;
    - freelist full: kept;
    - switch: unset gives 1, "0" gives 0, "1" gives 1, "off" gives 1.
  - The two call-site hunks in mprotect_exec were **not** compiled: the whole file needs the iOS SDK and Wine headers. They were read-checked only.
  - tests/host/check-pool-startup-budget.py: its madeira-jit.js assert (:251 `let prepResp = prepare_memory_region(addr, x1);`) still passes. The script then fails at a later compile step that also fails on pristine (`ios_pool_low_carve_max` undeclared in its fixture).
  - tests/host/check-jit-method.py: PASS.
- **Not checked:** behaviour on a device. Whether XNU leaves the original mapping intact when `vm_remap(VM_FLAGS_OVERWRITE)` fails: the existing code already assumes so with its `mprotect( base, size, PROT_READ )`.

## Laptop compile: pending

## Second review: pending
