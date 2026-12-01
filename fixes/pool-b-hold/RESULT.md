# RESULT: pool-b-hold (laptop, Dec 1)

**PASS WITH NOTES, in 184 as step 06 (fix/build-0.2.184). Default OFF: madeira.cfg pool-b-hold = 1.**

- Rebase: -1 applied on 183 with offsets only. pool-b-hold-2.patch is against the 184 steps (app/Madeira paths) and applies with --fuzz=0 on the 36-step and 37-step 183. The full apply-delta-0.2.184.sh: 02-06 ok on both.
- Default OFF: confirmed (`madeira_cfg_bool("pool-b-hold", 0)`), texts updated. Note: the 05:20Z "refreshed" copy was not on origin (branch head was still d8bcd1e7, default ON); the laptop flipped it.
- Second review (independent): -1 FAILED. On a real stack (guard page + stack + strings) the hold started inside the stack and held nothing, with no log. Fixed in -2 (walks up to 8 regions; logs released / nothing held / skipped). Re-review: PASS WITH NOTES. Details in REVIEW.md.
- Native: iOS clang compile of JITAllocator.c: 0 errors, same 4 warnings; static +20 B, no arrays; no startup vm_deallocate.
- Host test: tests/host/check-pool-b-hold.py (in step 06, copy here): PASS 6/6. Compiles the real constructor on a mock VM map.
- Swift: whole-app typecheck with -2: 0 new errors (only Squeeze).
- Catalog: pool-b-hold entry added to gen-config-catalog.py (step 06).
- Pre-existing, not this fix: check-pool-split.py fails at `jit_pool_offset = cand + alloc_size` on 183 too.
- Not device-tested. Retest list in README.md.

## 2026-12-01T17:13Z Dave the Diver layout
Rev 2 does not look at the tag of the region the placeholder ends at, so a tag-1 region is handled like the stack. New host test case 1d (tag-1 region at 0x16ee7c000): holds 0x16f000000+272MB, state 1. PASS. 184 step 06 updated (test only); applies on both 183 trees.
