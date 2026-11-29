# upstream643-wininet-status-log (log only, Wine)

Credit: TimmyTurner51 (github.com/TimmyTurner51), upstream PR https://github.com/willfaust/Madeira/pull/643 (open, not merged). Madeira GPL-3.0 code, same license as ours (rule 5 OK). Commit authorship kept: apply 01 with `git am` so the From line stays.
Applies (checked Nov 29 against the real 0.2.181 source zip from the camhoc release, SOURCE-INFO 03:48 MST): 01 applies clean (git apply --check). The inner Wine patch, with 02-off-switch.patch applied, dry-runs clean inside wine/ (patch -p1, small offset). The PR's own host test passes after apply.
Not compiled. Review: none yet (needs laptop second review).

What: same as 641 for wininet (its own HTTP stack): [http-inet] lines in dlls/wininet/http.c. Off switch: 02-off-switch.patch, same env.MADEIRA_HTTP_LOG = 0 as 641 (one switch for both). Ship with 641. Same privacy note and same Wine-tree apply note.
