# raw-abs-delta (Batman: Arkham Asylum title screen ignores touch taps)

Patch: `raw-abs-delta.patch`, against the 0.2.181 source (`source/madeira-0.2.181/Madeira/ContentView.swift`, `HardwareInput.swift`). `patch -p1 --dry-run` OK. NOT compiled (no iOS toolchain here). Needs the 183 files to confirm the same code (183 log shows `[trackpad-click-sync]`, which exists in 181).

## Evidence (183 iPad log, batman-183-2026-11-30.zip, batman.log)
`[trackpad-click-sync] press at cursor 574,476`, `drv_post_mouse flags=0x8001 x=574 y=476` (abs move), `program reads the mouse by: raw (motion=0 rawLook=0)`, `[rawinput-probe] mouse packet #1 usButtonFlags=0x1 lLastX=0 lLastY=0`, `#2 usButtonFlags=0x2`. No raw packet for the abs move. Cause UNPROVEN: fits a game whose own cursor only moves by raw deltas.

## Fix
In `postPointer`, after the trackpad-click-sync abs move, if the program has raw mouse registered (reader flags raw or rawCapture) and no hardware mouse owns relative motion: post a relative (-30000,-30000) step (game cursor clamps to its corner, assumed), then a relative (x,y) step, then an abs move to put Wine's cursor back, then the press. Log: first 5 `[raw-abs-delta] home then +X,Y before press`.
Assumptions to verify on iPad: the game clamps its cursor at 0,0; no game-side mouse acceleration (else it lands off target); same-frame delivery is fine (no delay added).

## Off switch
`env.MADEIRA_RAW_ABS_DELTA = 0` in the game's own config. Default on, acts only when raw mouse is registered.

## Other games to retest (rule 16)
Any game with raw mouse registered that takes trackpad clicks: Dave the Diver, Detroit (tap-premove tests, retest #62/#65), Megabonk, CS2 menu. Look for clicks moving off target.

## iPad test
Batman, tap CLICK TO START with touch: expect `[raw-abs-delta]` line, `[rawinput-probe]` with nonzero lLastX/Y before the press, title advances.

## Online
Searched Wine raw input absolute move / WM_INPUT / software cursor, and Batman AA UE3 cursor stuck on Wine/Proton/Winlator. Found only generic Wine reports: https://list.winehq.org/hyperkitty/list/wine-bugs@list.winehq.org/thread/D3QLXMBHHI5DK7IJQLPZFBZICJU6IBPG/ (58301, SendInput MOVE does nothing), https://list.winehq.org/hyperkitty/list/wine-bugs@list.winehq.org/thread/F6XRBWAOG6W5VFVZDKPX7MBZXK32YC27/ (57413, mouse stuck mid-screen), Wine MR 5869 winewayland raw mouse (list thread VT7UKWDI2ZGVOJKRNJBCBUKRWOB3UBNG). None match Batman. Titles only, I did not open them.
