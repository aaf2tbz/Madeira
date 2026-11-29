# upstream639-pool-img-top (log only)

Credit: TimmyTurner51 (github.com/TimmyTurner51), upstream PR https://github.com/willfaust/Madeira/pull/639 (open, not merged). Madeira GPL-3.0 code, same license as ours (rule 5 OK). Commit authorship kept: apply 01 with `git am` so the From line stays.
Applies (checked Nov 29 against the real 0.2.181 source zip from the camhoc release, SOURCE-INFO 03:48 MST): 01 applies clean (git apply --check). The PR's own host test passes after apply.
Not compiled. Review: none yet (needs laptop second review).

What: when the JIT pool runs out, prints [pool-img-top] lines naming the 8 modules that copied the most bytes into the pool (build/ntdll-unix/virtual_ios.c, +68). No allocation change. Off switch: 02-off-switch.patch adds env.MADEIRA_POOL_IMG_TOP = 0 (ours, not in the PR). Value: Requiem/Cyberpunk/BO3 pool-exhaustion logs today say the pool is full but not who filled it. Note: his comments say ml1435; that number is upstream's, check it doesn't clash with our ml numbering.
