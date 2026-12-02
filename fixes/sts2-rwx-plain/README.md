# sts2-rwx-plain: add env.MADEIRA_X64_RWX_PLAIN = 1 to Slay the Spire 2's built-in recommended list

Cameron's go: coordinator relay Nov 21 09:48Z after his "kinda not as bad, it's fine" (glitches) on the device test.

## Why (device-tested, iPhone18,2, Nightly 0.2.70)
- Without the line (log madeira-log 2, 02:09 run): fps 5-56. Slow 5 s windows carry ~24,000 `iOS NtProtect-sync: triggered` (RWX->RX per 4 KB page in .NET code memory) plus `Handled self-modifying code`; 40 fps windows ~100.
- With the line (log SlayTheSpire2.exe-2026-11-21_02-33-13): `[x64-rwx] MADEIRA_X64_RWX_PLAIN=1 -> 64-bit guest RWX memory is plain read/write in every 64-bit process`, 0 NtProtect-sync, steady 40-42 fps for ~2 min, one 10 fps dip. Cameron: glitches "not as bad, it's fine".
- Cause of the slow stretches: matched in timing and removed by the switch; exact mechanism not traced.
- BCD 0.1.686 (ideas only) suggests the same switch for StS2 (rule x64-store-storm-played).

## What
GameRecommendations.swift, the slayTheSpire2 list (added by sts2-recommended): one line `env.MADEIRA_X64_RWX_PLAIN = 1`, list version 1 -> 2. No code change; the switch already exists (build/ntdll-unix/virtual_ios.c).
Patch is a hunk against the list text as sts2-recommended added it (no line numbers): build thread applies it by hand or with `patch --fuzz`, and confirms the 0.2.70 list still matches.

## Off switch
`env.MADEIRA_X64_RWX_PLAIN = 0` in the game's own config (or delete the line). Other games unchanged.

## Fix marker
src:app/Madeira/GameRecommendations.swift | env.MADEIRA_X64_RWX_PLAIN = 1 (inside slay-the-spire-2). Device log: `[x64-rwx] MADEIRA_X64_RWX_PLAIN=1`.

## Not checked
- Not compiled; check-game-recommendations.py not run (no Swift/source here). Whether version 2 re-offers the list to players who already have a config depends on GameRecommendations' version handling (not read this session).
- One 2.5-minute device run only.
