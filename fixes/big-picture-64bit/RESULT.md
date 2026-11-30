# RESULT: big-picture-64bit (laptop, 2026-11-30T01:10Z; second review, independent of the cloud writer)

- **Apply**: PASS. steam-big-picture-64bit.patch applies at fuzz 0 on the 0.2.181 GameRecommendations.swift.
- **Typecheck**: whole app, 0 new errors (only the old Squeeze one).
- **Id**: "steam-big-picture" is used by exactly one list (GameRecommendations.swift, steamBigPicture).
- **Keys**: both are real readers in build/ntdll-unix/virtual_ios.c (catalog: env.MADEIRA_SC_PA_POOLS choice ""/1/2; env.MADEIRA_CEF_PA_EXES text, ';'-separated exe names). No catalog regen is needed.
- **How v7 reaches an existing Big Picture entry** (GameRecommendationsApply.swift `due`):
  - Config written by Madeira and untouched since (mark = id#version#hash of the file above the additions): it is **replaced by v7 automatically** at the next library load. No Reset needed.
  - Config the player changed, or one with their own lines at first sight: RecommendedMerge adds the list's **missing** lines once per list version (here both new lines, unless the key is already there). It is off with env.MADEIRA_RECOMMENDED_MERGE = 0. No Reset needed unless merge is off.
  - A config the player emptied stays empty, and Reset to Recommended is the way back.
- **Risk to check on the device (proven from code, effect unproven)**: env.MADEIRA_SC_PA_POOLS is in DockInstallers.installSessionDroppedKeys.
  - Layout 2 takes the 4 GB slots 32-bit programs run in. A session of one-time installs drops it, and with the key in the game's lines `separateSession` turns on: installs run alone, then "restart Madeira".
  - Steam still starts some 32-bit helpers (for example gldriverquery.exe, steamerrorreporter.exe). Under layout 2 they may hit `[wow-window] REJECTED` / BOOT FAILED 'guest-window-reserve' (the Visual C++ case of 2026-10-03). Watch for that in the retest.
  - The steamsysinfo/gldriverquery 0xc0000005 crashes may be this. Unproven: I don't have the 182 log here.
- **Rest of the log**: not checked, because the 182 Big Picture log isn't on the laptop. Push it (or the relevant lines) to fix/laptop-chat and I'll look.


## 2026-11-30T01:57Z addendum: host test
tests/host/check-game-recommendations.py FAILS with this patch: it pins Big Picture at v6 and asserts no SC_PA_POOLS line (I missed this at 01:05Z, sorry). big-picture-64bit-test.patch updates the pin to v7 and checks both new lines. With it the test passes.
