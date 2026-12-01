# game-page-fix: Fix this game + Reset to Recommended where they are easy to find (for build 184)

Thread "Build one-tap auto-fix for games", Dec 1 2026. Cameron's go: B and C of the mock-ups (mockups/auto-fix-placement/); A skipped (his long-press menu is full); the copies in Advanced stay. Base: source/madeira-0.2.181 + pending-prs/auto-fix applied first. `game-page-fix.diff` (`patch -p1`, dry-run OK on that tree; NOT compiled, not device-tested).

## B. Game page
Two bordered buttons right under Play (`gamePageFixRow` in Library.swift, both the phone and the wide layout): "Fix this game" and "Reset to Recommended", same wording and same actions as Advanced (`AutoTune.fixThisGame`, `resetToRecommended` with its own confirmation question). A note under them says what happened. Off: env.MADEIRA_GAME_PAGE_FIX = 0.

## C. After a failed launch
The existing "<game> Stopped" box gets a "Fix this game" button and a first sentence ("It closed the same way twice. Madeira knows one fix to try.") only when auto-tune has an offer waiting, which exists only after the same failure twice. Get Help and Not Now stay. Off: env.MADEIRA_STOPPED_FIX = 0.
Difference from the mock-up: no "Reset to Recommended" in this box. It is a native alert and Reset overwrites the config; it stays on the game page and in Advanced.

## Not done / limits
- Tapping Fix in the Stopped box closes it with no confirmation text (the lines show under Advanced > Fix this game and in the log `[auto-fix] ... applied`). Say if a toast is wanted.
- Controller ring: two new pad items (gp-fix, gp-reset) copied from the ga-reset pattern; ring order not checked.
