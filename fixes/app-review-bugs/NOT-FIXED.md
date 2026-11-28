# App-review bugs with no code fix in this batch (Nov 28)
- 7 "Will it run?" card + Known issues: LaunchCheck.swift is not in 0.2.180, not in the PC source zips (Wave 13, Test 11, BattleNet Test 8, 0.2.1 Test 22, 0.2.100) and not on claudepot within 3 levels. INDEX.md:353-357 says builds 49/50 had it. The code is lost, so it is a new feature to write, needing Cameron's yes.
- 9 iOS kills Madeira while a game quits (0x8BADF00D): the metal-gate fix is already queued; other causes unproven.
- 10 Black screen until an app-switcher swipe: swipe test is retest-queue row 14; no fix without its result.
- 11 Controllers stuck in menus: Controllers thread owns it, waiting on Matrix's details.
- 12 Taps miss at some resolutions: only the tap-hit diagnostic exists; needs its log first.
