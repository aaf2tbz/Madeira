# upstream-615-ubisoft-split (willfaust/Madeira PR #615, author Russell Barton; credit them)
All 19 commits of the PR as separate patches (git format-patch, author kept), NOT applied, NOT checked against any tree. Whole PR = 66 files, +6056/-572. Purpose: Ubisoft Connect, Far Cry 3, Far Cry 4.
Lower-risk pieces to try first (judged from commit titles only): Recommended settings for Ubisoft Connect/FC3/FC4 + docs/UBISOFT.md; Dock: external-folder one-time installs; Dock: shared launcher in the prefix (registry value, no reinstall); OpenGL: 32-bit GL strings stay in the process.
Medium-high risk, needs a device test: FEX split-lock inline atomics (MADEIRA_FEX_SPLIT_LOCK), KILL_REAP, SELF_WRITE, X64_HOOK_ZONE, JIT pool code-buffer changes, pad xbox360 mode, wine pin bump.
Cameron decides: the two-byte libcef.dll edit (MADEIRA_UBI_CEF) changes a vendor file.
