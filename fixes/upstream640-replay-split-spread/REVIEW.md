# upstream640-replay-split-spread (log only)

Credit: TimmyTurner51 (github.com/TimmyTurner51), upstream PR https://github.com/willfaust/Madeira/pull/640 (open, not merged). Madeira GPL-3.0 code, same license as ours (rule 5 OK). Commit authorship kept: apply 01 with `git am` so the From line stays.
Applies (checked Nov 29 against the real 0.2.181 source zip from the camhoc release, SOURCE-INFO 03:48 MST): 01 needs fuzz; use 01b-rebased-on-181.patch, which applies clean (git apply --check). 640 and 642 stack in either order. The PR's own host test passes after apply.
Not compiled. Review: none yet (needs laptop second review).

What: two commits in madeira-d3d12/src/pe/madeira_d3d12.c: per-command slowest time and over-threshold count in the replay-split cost line (ml1436), and how stale a submission is when Reset waits on it (ml1437). Off switch: already gated by the existing per-game replay-split = 1 (off by default); nothing runs without it. Needs madeira-d3d12 rebuild.
