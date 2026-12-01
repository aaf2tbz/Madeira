# reached-gameplay (Dec 1 2026) — iPad test hooks only
Online: devicectl `--payload-url` must come BEFORE the bundle id (callstack/agent-device issue #2998, fixed in PR #3017, merged d3c9d05); after the id it is passed to the app as a plain argument and no link opens. Sources for how others judge "in game": only generic smoke-test advice (frames + no crash); nothing Proton/Winlator-specific found. Our own AutoTest (AutoTest.swift judge: shown frames in 30 s) is the closest design. No BCD code.

## What it does
Adds to `enum IPadTestHooks` (SavesAndShortcuts.swift, patch on the 0.2.181 tree, `patch --dry-run` and apply checked; NOT compiled, no Swift here: laptop compile via build thread).
1. **Reached-gameplay watch.** Once a second it samples `madeira_shown_frame_count()` of the running game. 5+ shown frames/s for 20 s in a row, game still running, then it logs
   `[ipad-hooks] reached-gameplay: <title> (steam <id>) 24.0 frames/s over 20 s, 41 s after start, picture ok (luma 0.31, spread 0.52)`
   and writes `Documents/test-hooks/reached-gameplay/<appid>-<time>.jpg` + `.json` (+ `latest.json`, newest 60 kept). Fires once per game run. Afterwards `gameplay-lost` (under 1 frame/s for 20 s) and `gameplay-back` lines.
2. **Picture check.** Screenshot of the key window (drawHierarchy) and a 16x16 brightness check. Black picture is retried every 10 s up to 6 times, then the line says `picture black (frames only)`. UNPROVEN: UIKit may not capture the Metal layer (it would read black); then the frame count is the signal and the PC screenshot stays the real check.
3. **Launch-hook diagnostics** (also in this patch, ContentView.swift + handle()): `[ipad-hooks] link received: <host>` for every hook link (proves the URL reached the app), `launch ... is waiting: library.enabled=.. game running=..` where launchPendingShortcut used to return silently, and `launch check 6 s after Play: game running=.. jit=.. error=..`.

**Off switch:** `env.MADEIRA_REACHED_GAMEPLAY = 0` (watch only; default on when hooks are on). Gate unchanged: iPad bundle id AND `env.MADEIRA_IPAD_TEST_HOOKS = 1`. Public/iPhone builds: the watch never starts; the two ContentView logs only print when `pendingSteam` is set, which only the hooks set. Needs gen-config-catalog to pick up MADEIRA_REACHED_GAMEPLAY.

## Honest limits (false passes)
- A menu or launcher that animates at 5+ fps passes. Candidate pass only: the screenshot is the verification. Cameron's pass rule (loads into the game) still needs a human look at `.jpg` (or the PC screenshot).
- A game at under 5 fps in real play never fires (threshold is a constant: gpMinFPS).
- Needs `shown` presents; Metal presents that iOS does not display are not counted (same counter the FPS readout uses).

## Why launch hooks did nothing on 183 (UNPROVEN, ranked)
I found no hook line in the 183 logs I have (batman-183 zip: only "armed" + status lines; the driver tapped there), so there is no log proving the cause. Leads:
1. **PC command order.** If the PC runs `devicectl device process launch ... <bundle-id> --payload-url <url>` the URL is an app argument, the app only comes to front, and nothing is logged. Use `--payload-url <url>` BEFORE the bundle id (see Online). Test: after sending, look for `[ipad-hooks] link received: launch` in madeira-log.txt.
2. **command.txt "done" can be stale.** command-result.txt is only rewritten by a new command; compare its timestamp with the write. "done" is written after `handle()`, and `handle()` always logs a `launch asked for`/`relaunch:` line, so "done" with no such line in madeira-log.txt means the result file was old or the log read was old.
3. **Quiet holds after the link** (new log lines show which): library not enabled, a game already running (launch becomes a relaunch and Madeira exits), JIT not on (`[jit-on-play]`), Steam Cloud hold, drive not mounted so the game is not in the library (`not in the library` line exists).
Reliable PC route proposal: write command.txt, wait for command-result.txt newer than the write, then read `[ipad-hooks]` lines and `status.json`; if no launch line within 10 s, fall back to tapping the card.
