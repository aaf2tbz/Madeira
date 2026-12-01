# pool-b-hold: hold pool-split's region B from image load (for 0.2.184)

**Default OFF.** madeira.cfg `pool-b-hold = 1` turns it on (madeira.cfg only: it is read before main). In 184 as step 06 (fix/build-0.2.184). The shipped revision is **pool-b-hold-2** (laptop, after the second review): see the end of this file.

Online: CodeWeavers MCC forum, ProtonDB, Steam MCC discussions, WineHQ bugs (Nov 30): nothing for this iOS pool failure. DroidDeck PR #3185 (GPL, idea only) signs in from the host's own WebView; not this problem.

## Proven (quoted, logs/halo-signin-183-2026-11-30.zip, Halo MCC, 0.2.183, iPad, same config)
- Sign-in depends on the pool: launch 2 `[pool-split] ml1036 pair placed: region A 0x148000000+624MB, region B 0x171734000+224MB, 848MB in all`, 0 EXHAUSTED, Xbox page drew "Welcome back". Launch 1: 608 MB single region, 5068 `[jit-pool] EXHAUSTED`, blank page.
- What differed: the same 223 MB read-write shared mapping (obj 0xe22239a2) sat at a different place.
  - Launch 1: `[big-map] before pool request: 0x16f7b0000+223MB tag=0 prot=3/3 share=2`, i.e. directly above the main thread's stack (`ml1135: the placeholder ended at the mapping 0x16ee7c000`), where region B goes. Then `[pool-split] no free run of 64MB or more between the pool and 0x180000000 — the pool stays one region`.
  - Launch 2: `[big-map] before pool request: 0x127f78000+223MB ...` (below the window), and B fit at 0x171734000.
- The run above the stack is free at image load (`[big-map] app start` lists nothing there) and nothing holds it, so placement of that mapping is chance. Same pattern in the earlier small-pool runs (Halo halo-run1/2, BO3 bo3-run1, Stardew, Terraria with a 223 or 249 MB block in that range). Owner of the mapping: unknown (tag 0, share=2). Donor/swap ruled out by control runs.

## Change (Madeira/JITAllocator.c, JITAllocator.h, StikJITHelper.swift; patch vs source/madeira-0.2.181, `git apply --check` clean)
- The image-load constructor (constructor 101, already holds the window and the run above it up to the stack) also holds the largest 16MB-aligned run of 64..512 MB directly above the mapping the first placeholder ended at, below 0x180000000, PROT_NONE (no memory). Only when the first placeholder was obtained, and only above it.
- StikJITHelper releases it right after the first placeholder, before the pool request, and logs `[pool-b-hold] rev=pool-b-hold-1 released 0x...+NMB`.
- The 223 MB mapping then has to go elsewhere (launch 2 shows a lower place works). If nothing else fits it, that is a new failure: watch for it.
- Default OFF; on: madeira.cfg `pool-b-hold = 1`.

## Checked / not checked
- C block: clang -fsyntax-only on the new block with stub types: OK. Not built for iOS, Swift not typechecked, not device-tested. Written against 0.2.181 source (the newest in source/; 183 source not in the shared folder): rebase onto 183 needed, check it still applies.
- Second review owed (someone who did not write it), REVIEW.md, host test (tests/host/check-pool-b-hold.py) owed.

## Retest (iPad, 184), 3+ launches each
Halo MCC (press Sign in), BO3, Terraria, Stardew. Pass = every launch logs `[pool-b-hold] ... released`, `[pool-split] ... pair placed` with region B >= 200 MB, no 223/249 MB block in 0x16f000000-0x180000000 at `[big-map] before pool request`, 0 EXHAUSTED, Halo sign-in draws. Rule 16 group: jit-pool-full-183 (Halo, Cyberpunk, BO3) + RE Engine pool group (pool code change: retest RE titles) + CEF group (Big Picture, BeamNG).

## pool-b-hold-2 (laptop, Dec 1): what changed after the second review
- **Rebased** onto 183 / the 184 steps (paths app/Madeira/...). pool-b-hold-1.patch applied with offsets only; pool-b-hold-2.patch is against fix/build-0.2.184 step 05 and applies with --fuzz=0 on the 36-step and 37-step 183 too.
- **Default OFF** confirmed: `madeira_cfg_bool("pool-b-hold", 0)`. The "pool-b-hold = 0 turns this off" texts now say `= 1` turns it on.
- **Fix (review must-fix 1):** the main stack is several regions (guard page, stack, argv/env strings, all VM tag 30). -1 started at the 16MB round-up of the FIRST region's end only: with a 16 KB guard at 0x16ee7c000 and an 8 MB stack that start (0x16f000000) is inside the stack, every FIXED try fails and nothing is held. -2 walks the regions above the placeholder's end (at most 8) and holds the bottom (64..512 MB, 16 MB steps) of the first free run of 64 MB or more below 0x180000000.
- **Fix (must-fix 2):** a log when it is on but nothing was held: `[pool-b-hold] rev=pool-b-hold-2 on, but nothing was held at image load: ...` (error), and `... on, but skipped: ... (early-pool-above)` for that case. Released: `[pool-b-hold] rev=pool-b-hold-2 released 0x...+NMB`.
- Catalog entry `pool-b-hold` (bool, default 0, Memory & JIT pool) in gen-config-catalog.py (184 step 06).
- Host test `tests/host/check-pool-b-hold.py` (copy here): compiles the real constructor against a mock VM map.
