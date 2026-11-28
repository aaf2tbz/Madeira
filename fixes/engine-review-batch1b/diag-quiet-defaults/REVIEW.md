# diag-quiet-defaults: review

## Self-review
- **Patch:** `diag-quiet-defaults.patch`. It touches:
  - build/ntdll-unix/virtual_ios.c (tls-probe dprintf, ios_lean_diag_virtual, ios_warmer_sweep_cycles);
  - madeira-d3d12/src/pe/madeira_d3d12.c (the ind-probe default and its comment);
  - build/tools/gen-config-catalog.py (the ind-probe and LEAN_DIAG notes);
  - tests/host/check-lean-diag.py (a footprint fixture and 4 cases).
  Apply with `patch -p1` from the Madeira root.
- **Applies cleanly:** yes, by dry-run on copies of pristine 0.2.180. It also stacks as the third patch after rwx-fail-honest and switch-parse-fixes (all three applied for real in sequence).
- **Clash check:** 114 pending-prs patches touching these files gave the same FAILED / "Reversed" counts on pristine and with this patch.
- **Host checks:**
  - `tests/host/check-lean-diag.py` on a tree with the patch: OK, 32 PASS lines (28 on pristine plus the 4 new ones). It compiles `ios_lean_diag_virtual`, `ios_lean_mprotect_log` and `ios_warmer_sweep_cycles` from the patched file with cc and runs them. Results:
    - unset at 2399 MB: full;
    - unset at 2400 MB: lean, sweep 300;
    - `MADEIRA_LEAN_DIAG=0` at 2400 MB: full;
    - `MADEIRA_WARMER_SWEEP_CYCLES=5` still wins;
    - the old cases are unchanged.
  - `python3 -m py_compile build/tools/gen-config-catalog.py`: OK. The catalog was not regenerated here.
  - The tls-probe hunk (ERR to dprintf with the same format and arguments) and the madeira_d3d12.c default were read-checked, not compiled (the PE build needs the mingw/Wine toolchain).
- **Not checked:** behaviour on a device. Whether the lean cadence hides a zone-corruption first-failure that the 2 s check would have caught. That is the trade-off the existing switch already makes.

## Laptop compile: pending

## Second review: pending
