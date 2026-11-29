# upstream638-perf-window-test (test only)

Credit: TimmyTurner51 (github.com/TimmyTurner51), upstream PR https://github.com/willfaust/Madeira/pull/638 (open, not merged). Madeira GPL-3.0 code, same license as ours (rule 5 OK). Commit authorship kept: apply 01 with `git am` so the From line stays.
Applies (checked Nov 29 against the real 0.2.181 source zip from the camhoc release, SOURCE-INFO 03:48 MST): 01 applies clean (git apply --check). The PR's own host test passes after apply.
Not compiled. Review: none yet (needs laptop second review).

What: adds tests/host/check-d3d12-perf-window.py, which pins that the ml1108 [perf] report prints before its counters are cleared. No runtime code. Off switch: n/a (test file only). Value: low; guards the [perf] lines the other ports rely on.
