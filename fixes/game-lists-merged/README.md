# game-lists-merged (laptop, Nov 29): one patch for the 7 recommended-list fixes

REPLACES these patches (apply none of them with it): planet-crafter-wg64, cyberpunk-pool-arena, recommended-working-configs (both files),
project-zomboid-rec-v3 (both files), elderfield-recommended-nocopy, yume-nikki-wow-free-gb, halo-steam-compat-appid.
Files: app/Madeira/GameRecommendations.swift, tests/host/check-game-recommendations.py. `patch -p1` from the Madeira root.

Order: apply AFTER subnautica2-engine-ini, batch 1b switch-parse-fixes and app-review-bugs-all (the other patches that touch these two files);
on plain 0.2.180 one test hunk (the version assert) fails without subnautica2-engine-ini.

What was merged by hand (the conflicts in the apply-all test):
- MERGED gets resident-evil-5, euro-truck-simulator-2 (recommended-working-configs), welcome-to-elderfield, yume-nikki.
- Extra lists: planet-crafter and halo-mcc; the SteamTitle count is len(MERGED) + 6.
- Lists tested without the fork defaults: planet-crafter, halo-mcc, resident-evil-5, euro-truck-simulator-2, welcome-to-elderfield.
- Versions: project-zomboid 3 (with subnautica-2), cyberpunk-2077 2 (pool-arena).
- Halo MCC's SteamTitle row (it rejected in the table) is first in steamTitles.
- Final count: 80 titles in the Steam table, 109 lists.

Check: tests/host/check-game-recommendations.py passes (exit 0) on the apply-all tree with this patch. The list contents are exactly the seven patches' own (no list text changed).
