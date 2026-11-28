# fork-setprogname-and-pre-indexed-str (fork 67776f6e30/Madeira, commits d5cc8cf and 413c229; credit the fork owner)
1. Keep the process name alive for setprogname: the whole app crashed after a game quit (LonaRPG), getprogname read a dead stack buffer. env_ios.c. Checked Nov 15: applies cleanly to source/test18 (git apply --check).
2. Write-fault emulator handles pre-indexed STR/STRB/STRH stores (otherwise endless refault/hang). signal_arm64_ios.c. Checked Nov 15: the source hunks apply to test18; only the test file hunk (tests/host/check-jit-alias-write-fault.py) is rejected, so drop that hunk or rebase it.
Not compiled, not device-tested, not checked against test25. Low risk (small).
