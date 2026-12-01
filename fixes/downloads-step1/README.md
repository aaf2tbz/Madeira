# downloads-step1: settings downloads (remote-recs) for 184 (Dec 1 2026, Cameron's go 05:51Z)
NO NEW CODE. Checked Dec 1 in source/madeira-0.2.181: RemoteRecs.swift (+ KillList, SharedConfigs) is ALREADY in the app, wired in MadeiraApp.swift (refresh) and GameRecommendationsApply.swift (replacement). The Nov 17 review fixes are in it (R1 base lines kept; R2 120-day expiry; R3 log lines "is in force"; R4 server check uses \p{C}, app ids 1..99999999, in get-help-server/pending/remote-recs/remoterecs.ts). Server endpoints /shared/recs, recs-set/-clear/-show were deployed Nov 17 with the list EMPTY (deploy-log). So the plan "put it in 184" is already true for 181; 184 needs nothing added except that it must not remove it.
Not checked: that build 183 contains the same files (183 source is not in source/); that the live Worker has the R4 fixes (pending/ copy has them, deploy-log does not say); that this build's Info.plist has MadeiraSharedConfigsKey (without it: OFF); nothing compiled or device-tested (README of remote-recs still says so).

## Off switches (WORKFLOW step 2)
App: env.MADEIRA_REMOTE_RECS = 0. Server: wrangler var RECS = "off" or POST /shared/recs-clear. No key in Info.plist: off.

## What is left to do (needs people, not code)
1. Build thread: before 184, confirm RemoteRecs.swift, MadeiraApp.swift refresh call and the Apply hook are in the 184 source, and the key is set (set-shared-configs-key.sh). Add to next-build-checklist.
2. Second review (fresh reviewer, not me): REVIEW.md here, check live Worker source == pending/remote-recs and the 183/184 source. Not done.
3. Device test on 183+ (after 1-2), harmless entry = test-entry.json: Terraria (Steam 105600) has NO built-in list, so a "remote-terraria" list applies; lines are the proven pair from terraria-rwx-plain-0.
   a. Get Help thread publishes it (admin POST /shared/recs-set; the admin key is theirs, not in chat).
   b. iPad: open the app once online; log shows `[remote-recs] newest file kept: 1 list`, then on Terraria's page tap Reset to Recommended (a config that was hand-edited or changed is not touched otherwise) -> log `remote-terraria v1 is in force for Steam app 105600`, config shows the two lines.
   c. Clear it (POST /shared/recs-clear): after the next refresh (up to 1 h, or app restart) Reset again -> lines go back to the standard list. 
   d. Set env.MADEIRA_REMOTE_RECS = 0 -> no [remote-recs] fetch lines.
   Note Terraria's iPad config already has the lines by hand (tests), so step b may show no visible change: use a game with an unchanged Madeira-written config, or temporarily delete Terraria's two lines first.
4. Only after 3 passes: use it for real fixes (list in plans/downloadable-packs-step1-2026-12-01.md). Entry rules: built-in id + version = built-in + 1 (never 99); copy all lines (entry replaces the lines in full for same-id).

## Games to retest after any entry (rule 16)
Any game whose list changes; with the list empty, golden games behave as before (retest 3 golden games on 184 once).
