# Review: elderfield-recommended-nocopy
Verdict: OK with nits (read-only review, nothing compiled; patch not applied).

Files touched: app/Madeira/GameRecommendations.swift (one SteamTitle row, one static list), tests/host/check-game-recommendations.py (one id added to the expected set). Same shape as the diva precedent.

Other games: the row has appIDs [3195440] and two folder strings, all other fields empty. The matcher code is not in the patch, so I could not confirm it.
- Empty `programs: []` has precedent only in the other direction (innerspace has empty appIDs and folders). If the matcher treats an empty array as "no filter", this row would match everything. Check the matcher.
- The folder "welcome to elderfield" is a prefix of the first one. If the folder test is `contains` or `hasPrefix`, it would also match a demo, playtest or soundtrack folder. Drop it if the full-game folder is enough.

Swift: hunk counts check out (+2 and +17 lines). The multi-line string is indented consistently with its closing `"""`. The comments are valid. The two hunks both start at line 1, so `patch` may need offsets. The README already says to dry-run it.

Python: this is a single-line replace, so it needs the whole line to match exactly. The line already differs from the diva patch's context (football-manager-27 added), so it must be checked against the real file. The Python check may also assert things about the new row.

README claims: the evidence matches what it quotes. The unproven parts are labeled as unproven. Nits: it says "319 MB" but 0x13376000 is about 321 MB. Also, EC_HOOK_TRACE=0 is already in the failing run's config, so it adds nothing there.

## Author follow-up (Nov 28), matcher read in 0.2.180 GameRecommendations.swift `match()`
- A Steam library entry (path without .exe) ends in `steamTitles.first { appIDs.contains(appID) || folders.contains(installFolder) }`: installFolder is the exact lowercase folder name right under steamapps\common, so "welcome to elderfield - full game" / "welcome to elderfield" match only those exact names. An empty `programs: []` adds nothing (existing rows, e.g. Glyphica, list only the fields they use; the .exe branch is a separate switch on program names).
- Still to do by the build thread: `patch --dry-run` (hunk numbers approximate) and tests/host/check-game-recommendations.py.
