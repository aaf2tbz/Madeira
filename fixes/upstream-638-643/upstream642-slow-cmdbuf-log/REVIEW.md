# upstream642-slow-cmdbuf-log (log only)

Credit: TimmyTurner51 (github.com/TimmyTurner51), upstream PR https://github.com/willfaust/Madeira/pull/642 (open, not merged). Madeira GPL-3.0 code, same license as ours (rule 5 OK). Commit authorship kept: apply 01 with `git am` so the From line stays.
Applies (checked Nov 29 against the real 0.2.181 source zip from the camhoc release, SOURCE-INFO 03:48 MST): 01 applies clean (git apply --check). The PR's own host test passes after apply.
Not compiled. Review: none yet (needs laptop second review).

What: madeira_d3d12.c logs [perf] slow command buffer when one buffer holds the GPU 100 ms or more, with its list/command count (64-entry table, spin lock, only read on slow buffers). Off switch: the log line sits in the existing perf report (madeira.cfg perf-log = 0 turns it off); the small table write per commit always runs. Needs madeira-d3d12 rebuild. Value: DX12 stalls (RE4, Cyberpunk, Elden Ring) show which submission stalls.
