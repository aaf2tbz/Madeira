# RESULT: elderfield-recommended-nocopy

Checked on the Linux laptop against 0.2.180-og.

## Compile / test: FAIL as written (test data), PASS with two test edits
- The patch's hunks have line numbers from another tree (`@@ -1,5 +1,7 @@` ...): `patch -p1` lands them with fuzz 1/2 and offsets ~1766/2034. I checked the result: the SteamTitle row lands at the end of the Steam table (after Cyberpunk 2077), the list before sonicGenerations: right places. `git apply` would refuse it; regenerate it with real context.
- tests/host/check-game-recommendations.py then FAILS twice:
  1. ('welcome-to-elderfield', 'the list ends with the tested defaults'): the list has no FORK_DEFAULTS block, so it must be in the "standard list, no fork defaults" tuple (as avicii-invector / halo-mcc are). Adding 'welcome-to-elderfield' there fixes it.
  2. Swift fixture: "74 titles in the Steam table, 103 lists": must become 75 / 104 (+ Welcome to Elderfield).
  With both edits: PASS (exit 0).
- Merged with the other game-list patches (my merged run of 5 + halo-steam-compat-appid gave 78 titles / 107 lists): this adds one more, so 79 / 108 expected. Not re-run as one tree yet.

## Review: PASS (data)
Matches by App ID 3195440 and two folder names; the two lines are what Madeira's own automatic fix adds after the failure. Not device-tested.
