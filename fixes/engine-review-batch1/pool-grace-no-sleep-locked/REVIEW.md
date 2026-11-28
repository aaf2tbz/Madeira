# REVIEW: pool-grace-no-sleep-locked

## Self-review
- Read ios_pool_alloc_range_ex (virtual_ios.c:3055-3160), its wrappers (:3606-3657, :3782-3797) and every caller (:19328, :21172, :21178, :21466, :21469, :21475, :22290, :37418). Locking per caller is listed in README.md.
- madeira-bcd lines: only the loop bound of the big-slot wait (:3101) is replaced by `wait_max`; the freelist loop's `waited >= 40` (ml1052 line) is split (:3145) so the cap is taken once, on the first pass where a range is pending. Nothing BCD is quoted in README.
- `ios_pool_grace_steps` is called only when a wait would actually happen, so its one-time log does not fire on calls that never wait.
- ios_pool_under_vmutex is __thread like ios_pool_last_same_image (:708); the wrapper raises/lowers it around one call, no early return between.
- Applies cleanly to pristine 0.2.180: yes (`patch -p1 --dry-run`, 7 hunks).
- Stacking with the other engine-review fixes in progress in the scratchpad (rwx-fail-honest, slot-reuse, both on virtual_ios.c): applied after this patch, all their virtual_ios.c hunks succeed (offsets 37-101 lines). No shared lines.
- pending-prs: no existing folder touches the grace waits or MADEIRA_POOL_GRACE_SKIP_LOCKED. Note: ow2-shared-section's host check slices from `static inline int mprotect_exec(`; this patch does not rename that function.
- Host check: full-file `clang -fsyntax-only` not possible here (wine config.h / build tree missing: "fatal error: 'config.h' file not found", same for the pristine file). Done instead: the new helper (`ios_pool_grace_steps`) and wrapper (`ios_pool_alloc_range_vm`) extracted from the patched file into a stub C file, compiled with `clang -Wall -Wextra` (no warnings) and run: unlocked -> 40, via wrapper -> 2 and counter back to 0, no_fallback -> 40, key renamed to MADEIRA_POOL_GRACE_SKIP_LOCKED and re-run: unset -> capped (2), "1" -> 2, "x" -> 2 (default), "0" -> 40 (old wait). The edited loop lines inside ios_pool_alloc_range_ex were not compiled.

Laptop compile: pending

Second review: pending
