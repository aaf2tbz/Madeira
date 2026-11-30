# RESULT: re9-pool-low-margin (laptop, 2026-11-30T01:33Z; second review, independent)

- **Apply**: PASS. It applies at fuzz 0 on my 0.2.182 tree (181 + the 7 delta steps). No 182 step touches GameRecommendations.swift.
- **Host test**: tests/host/check-game-recommendations.py FAILS as shipped, because line 503 pins resident-evil-requiem at version 2.
  - Fix: fixes/re9-pool-low-margin/re9-pool-low-margin-test.patch moves the id to the version 3 tuple. With it, the test passes.
  - Nothing else in the test pins Requiem's lines (only the id list at :74).
- **Swift typecheck**: whole app, 0 new errors.
- **Review: PASS WITH NOTES**
  1. pool-low-margin does **not** change the pool size. It is read only in takeLowRegion (StikJITHelper.swift:1633), which runs at :1144, after the pool size is fixed at :833 ("no hole fits ... SHRINKING to ...").
     - A smaller margin makes region C (FEX's code buffers) up to 64 MB bigger. That leaves more of the pool for DLL copies, which plausibly fixes the MSWSOCK EXHAUSTED.
     - The 272 MB vs 352 MB pool difference is the normal launch-to-launch variation, not this setting. The README and the new code comment ("pool-low-margin = 64 gave 352MB") credit the margin for it: please reword.
  2. The margin keeps room below the window for child processes' relocatable main exes (comment at :1614: GTA V's PlayGTAV/Launcher/RockstarService). Whether 64 MB is enough for any re9.exe child is unproven: nothing in the tree names one. Precedent: Elliot ships 32. The one device run showed no child failing in its first 54 s.
  3. The demo list (resident-evil-requiem-demo v1) has no exe-window-mb or pool-low, so the line would do nothing there.
  4. Version path: an untouched v2 config is rewritten to v3 automatically. A changed config gets the line through RecommendedMerge (unless the player has the key). No Reset needed.
