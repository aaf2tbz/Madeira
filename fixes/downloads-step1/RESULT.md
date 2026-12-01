# RESULT: downloads-step1 (laptop, Dec 1)
**(1) Present in 183/184: yes.**
- In the 184 tree (183 + steps 02-08), RemoteRecs.swift (233 lines), KillList.swift and SharedConfigs.swift are all there.
- MadeiraApp.swift:84-87 refreshes at start: SharedConfigs, RemoteRecs, RemoteRunStatus, KillList. KillList.apply() is at :26.
- The Apply hook is GameRecommendationsApply.swift:51-52 (RemoteRecs.replacement) and :77-79 (shared configs). The catalog row env.MADEIRA_REMOTE_RECS (default 1) is there.
- No 184 step touches these files.

**(2) Key: the PC must check.** set-shared-configs-key.sh is NOT in the source tree. It is a PC/build-side script. Without MadeiraSharedConfigsKey in the built Info.plist, RemoteRecs, SharedConfigs and KillList are all off (SharedConfigs.swift:41-46; RemoteRecs.entries/refresh need publicKey). RemoteRecs.refresh also needs the Get Help key (GetHelp.key).

**(3) Fresh second review of RemoteRecs.swift: PASS WITH NOTES.**
- Signature: the file is verified on download and again when read. One unsafe entry refuses the whole file. An older `made` is refused (no replay). A kept file over 120 days is not used. Off: env.MADEIRA_REMOTE_RECS = 0.
- A built-in id needs a higher version. A remote- list needs app_ids and loses to a built-in list. Lines go through SharedConfigs.safe, and switches come from a fixed set.
- Notes:
  - (a) The check time is saved before the request, so a failed fetch waits 1 h.
  - (b) A download is not size-capped before JSON decode. It is signed, so this is low risk.
  - (c) Expiry uses the device clock.
  - (d) A file with the same `made` is accepted again (harmless).
  - The live Worker was not compared with pending/remote-recs (no network access to it).
- Host tests: check-remote-recs PASS, check-kill-list PASS.
- check-shared-configs: 1 FAIL ("only a game with the standard list takes a shared one"). This is old, from 183, not 184: the test still expects the pre-183 line, and 183's GameRecommendationsApply.swift:78 also lets `engine-` lists take a shared one. The test needs updating, not the code.
