# helper-tail-cap (for 0.2.184): cap the JIT-pool tail code buffer of named helper programs

Status: SPEC ONLY, no patch yet. Needs the native source (ntdll-unix virtual_ios.c `ios_pool_code_cap` / the `[jit-pool] tail BIG` path, rev ml480), so the laptop writes it. Then a second review by someone who did not write it (WORKFLOW), REVIEW.md, and the host check.

Online: CodeWeavers MCC forum, ProtonDB, Steam MCC discussions, WineHQ bugs: nothing for this iOS pool failure. Prior art (idea only, licence not checked, no code copied): Playport patch 0233 "ntdll: cap a JIT code-buffer grant at 64 MiB, not 128" (plans/playport-all-patches-2026-11-28.md line 237).

## Why (quoted, 0.2.183 Halo MCC, logs/halo-183/halo-183-2026-11-30.zip, halo-run2.log)
- Xbox sign-in page blank = MCC's CEF renderer cannot load its DLLs: line 38140 `[jit-pool] EXHAUSTED (image 0x71c4540000+0x45a000): want=0x460000 bump=0x1a7f8000/0x379f0000 tail_resv=0x1c9f8000 ...`, then `[dll-missing] ... L"libcef.dll" status=c0000135`, `[child-end] unrealcefsubprocess.exe status=0xc06d007e`.
- Line 16120: `[jit-pool] tail BIG: granting 0x8000000 (tail_resv=0x300c000) rev=ml480` for process 0x130 = SteamService.exe (32-bit, line 16075 `[iOS-xins] tracker=... SteamService.exe`). Then line 33128 another 32 MB grant.
- 0.2.181 (claudepot\logs\cam-181-2026-11-29\Halo\madeira-log-session-0921.txt line 15534) refused the same 128 MB ask: `tail CAP: refusing 0x8000000 (cap 0x4000000, ...)`.
- The renderer needed ~0.1-4.5 MB per DLL. 128 MB in one helper is the largest single tail user in the run.
- UNPROVEN that the cap alone makes the sign-in page draw: the head (image copies) is also near full. Proof = the retest below.

## What to write
- New per-game switches, OFF by default (no change for any game without them, incl. OW2/BO3 which rely on 128 MB carves, see code-buffer-big):
  - `env.MADEIRA_HELPER_TAIL_CAP_MB = <N>` (e.g. 32): the most one tail code-buffer grant may be for a process whose exe is in the list below. FEX already halves down on refusal (`so FEX halves down`), so refusing above N is enough.
  - `env.MADEIRA_HELPER_TAIL_CAP_EXES = SteamService.exe,steam.exe,steamwebhelper.exe` (case-insensitive, comma list). Unset with CAP set = only exes that are NOT the game's main exe.
  - Off: delete the lines, or `env.MADEIRA_HELPER_TAIL_CAP_MB = 0`.
- Log once per process: `[helper-tail-cap] rev=helper-tail-cap-1 exe=<name> cap=<N>MB refused=<ask>`.
- Must not grow __bss/startup (181 crash lesson). No change to the main game's caps.

## Retest (iPad, 0.2.184), Halo's own config adds
```
env.MADEIRA_HELPER_TAIL_CAP_MB = 32
env.MADEIRA_HELPER_TAIL_CAP_EXES = SteamService.exe,steam.exe,steamwebhelper.exe
```
Pass = no `[jit-pool] EXHAUSTED` before the sign-in, `[child-end] unrealcefsubprocess.exe` not 0xc0000135/0xc06d007e, sign-in page draws (Cameron signs in himself).
Rule 16 retest group (games/README.md#cef-big-picture): only games that add the lines change; if it becomes a default later, retest Steam Big Picture, BeamNG.drive menu, Halo MCC launcher, and OW2/BO3 (tail carves).

## Also retest: Cyberpunk 2077 (added Nov 30 by coordinator)
183 dies on `[jit-pool] EXHAUSTED ... want=0x4a3c000 bump=0x1f868000/0x38000000` then `cyberpunk2077.exe status=0xc0000135` (zip cyberpunk-load-2026-11-30-b.zip, not read by this thread). The ask is a 74 MB image for the game itself, so a helper-only cap helps only if helpers hold the tail in that run. Check its `[jit-pool] tail BIG` lines before adding the config lines; unproven either way.

## Part 2 (Cyberpunk): NOCOPY for named exes only, added Nov 30
Evidence (Cyberpunk thread, run b on 183, games/pages/cyberpunk-2077.notes.md line 33; zip not read by this thread): `[pool-img-top]` copies before the game exe: cpLauncher.exe 88.1 MiB, libxess_fg.dll 43.5, shell32 38.8, video64 26.4, kernelbase 25.2, steamclient64 24.8; pool 632 MB; then `[jit-pool] EXHAUSTED ... want=0x4a3c000` and `cyberpunk2077.exe status=0xc0000135`. Global `env.MADEIRA_X64_IMAGE_NOCOPY = 1` crashes the launcher (`PocoFoundation.dll+0x27cfe ... redprelauncher.exe`, 181, proven before/after), so it can't be used.
No existing switch limits NOCOPY to one exe (only the global switch and JIT-pool auto).
- New switch, OFF by default: `env.MADEIRA_X64_IMAGE_NOCOPY_EXES = Cyberpunk2077.exe` (case-insensitive comma list of image file names, exe or dll). An image whose name is in the list is mapped the way the global NOCOPY maps it; all other images keep the copy. With the global switch on, the list changes nothing.
- Log once per image: `[nocopy-exes] rev=nocopy-exes-1 <name> mapped without a pool copy`.
- Same file area as the global NOCOPY check; reuse it, don't add a new path.
- Retest, Cyberpunk's own config adds `env.MADEIRA_X64_IMAGE_NOCOPY_EXES = Cyberpunk2077.exe`. Pass = no EXHAUSTED for cyberpunk2077.exe, the launcher still starts (no PocoFoundation fault), it reaches the intro and then gameplay.
- Unproven: whether the game exe itself runs without a copy (the launcher didn't).
Both parts are in one folder because they are the same failure class (pool spent before the program that needs it). They are separate switches and can ship apart.
