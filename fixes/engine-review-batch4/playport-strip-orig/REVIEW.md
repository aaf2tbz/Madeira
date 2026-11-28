# Self-review
- Made with a small script: split each queued patch at `diff --git`, dropped sections whose path ends in `.orig` (all are `new file` sections), removed their ` create mode` lines and replaced the `N files changed` line with `git apply --stat` of the cleaned file.
- 0001: 5 -> 3 sections; 0002: 13 -> 7; 0003: 3 -> 2; 0004: unchanged (no .orig).
- Applies cleanly: `git apply` of the four cleaned patches in order on a copy of pristine 0.2.180 FEX: no errors. Also on a copy with the all3 FEX files (the 53 earlier patches) laid over it: no errors.
- Same result: pristine + the 4 queued patches vs pristine + the 4 cleaned patches, `diff -r -x '*.orig'`: identical. The queued set leaves 9 `.orig` files, the cleaned set 0.
- Host check: not applicable (no code).

Laptop compile: pending
Second review: pending
