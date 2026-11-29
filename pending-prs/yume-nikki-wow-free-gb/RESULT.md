# RESULT yume-nikki-wow-free-gb (laptop, 0.2.180)

applies (p1 clean: GameRecommendations.swift + check-game-recommendations.py)

Host test: tests/host/check-game-recommendations.py FAILS with the patch as is: line 957 `R.steamTitles.count == 74 && R.all.count == 103` (now 75 / 104). With that line bumped to 75 / 104 (add "Yume Nikki" to its message) the whole test passes (exit 0). Note: elderfield-recommended-nocopy also changes these counts; set the final numbers once in the merged game-list result.

Review: PASS (after the count bump)
- Same shape as Portal / Hades II lists; app ID 650700 matches regardless of the folder-name guess.
- Not compiled with the iOS SDK separately; the host test builds GameRecommendations.swift with swiftc and runs it.
- Unproven that the game then runs on a short map (README risk 1).
