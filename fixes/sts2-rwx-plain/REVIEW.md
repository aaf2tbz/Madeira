# REVIEW: sts2-rwx-plain (second reviewer, fresh; read README, patch, GOLDEN-GAMES, INDEX/library greps only)

**Files touched:** app/Madeira/GameRecommendations.swift only: slayTheSpire2 list +1 setting line (+1 comment), version 1 -> 2. No native code.

**Who else is affected**
- Every 64-bit process in the StS2 session, not just SlayTheSpire2.exe (log line says so). With StS2 started through the Dock (it needs Steam, INDEX l.185) that includes steamwebhelper (64-bit CEF/V8 JIT, a code writer like .NET), any 64-bit crash reporter, and Wine's 64-bit helpers. Today (unset) only processes that map jvm.dll get plain RWX (library l.3734).
- Plain RW means stores into code memory are not emulated, so correctness rests on the 16 KB SMC traps (fex-patches 0005). PZ needed `0` on build 48, before 0005 (library l.1161); the same class of bug would return if 0005 is ever dropped.
- Resident session (Wine stays up between games, INDEX l.157): 18 native switches are re-read per game. If X64_RWX_PLAIN is not one of them, the next game in the same session (e.g. Stardew, a golden game) would inherit it or StS2 would miss it. Not checked.
- Players: version 2 may re-offer or rewrite configs of players already on v1 (README admits handling not read).

**Invariants:** other games' lists unchanged; unset stays automatic (jvm.dll only); `0` still forces off; the StS2 list never ends up blank (code 45, INDEX l.205).

**Golden games to run** (same session as StS2 where possible): Stardew Valley (.NET, #4) right after StS2 and before it; Silksong (#1) and RimWorld (#8) after StS2 (64-bit JIT games); 7 Days to Die via Dock (#2, Steam/steamwebhelper path). Plus StS2 itself via Dock, 2 launches, 60 s+, open the Steam overlay / store page once.

**Issues**
1. INDEX l.109 says the switch was NOT in Test 7 / Wave 40 code. Confirm it is in the 0.2.70 virtual_ios.c being built (README asserts it; build marker `[x64-rwx] MADEIRA_X64_RWX_PLAIN=1` on device proves it).
2. Confirm X64_RWX_PLAIN is among the per-game re-read native switches (build/madeira_env_gen.h) or document that it forces a restart.
3. Confirm GameRecommendations' version 2 handling does not overwrite player edits; run check-game-recommendations.py.
4. Glitches remain ("not as bad"); one 2.5 min run, mechanism not traced. Stale-code risk in .NET tiered JIT is unexcluded.
5. Docs: library l.1197/1246 describe the switch as "64-bit Java"; add the .NET/StS2 use.

**Verdict: OK with changes** (queue once 1-3 are checked by the build thread; 4-5 are notes).

## Author follow-up (Nov 21)
- Switch present in 0.2.70: proven by the device log line `[x64-rwx] MADEIRA_X64_RWX_PLAIN=1 -> 64-bit guest RWX memory is plain read/write in every 64-bit process` (SlayTheSpire2.exe-2026-11-21_02-33-13). That run went through the Dock with Steam up and played ~2.5 min; no Steam client trouble seen in the log (not specifically checked for steamwebhelper).
- Left for the build thread: whether the key is re-read per game with the resident session, and how list version 2 treats players already on version 1.
