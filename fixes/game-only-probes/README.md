# game-only-probes: log-only probes written for one game are off for every other library game (for build 184)

Thread "Limit game-only probes to their games", Dec 1 2026. From plans/stale-audit-2026-11-30.md section 5 item 3, Cameron OK'd acting on it ("make it so just the game that needs them on"). Base: source/madeira-0.2.181. Swift only (LibraryBCD.swift, ContentView.swift, ConfigCatalog.generated.swift). NOT compiled (no Swift here), NOT device-tested. The C/C++ engine source is not in the 181 package, so the engine's "on unless 0" reads are untouched.

## What
Before a library launch (ContentView.runWineFullSequence, after reassertBCDSwitches) the app exports `0` for each probe whose game this is not:
| Probe | Stays on for |
|---|---|
| env.MADEIRA_EC_EXIT_PROBE, env.MADEIRA_EC_PTR_ORIGIN (Overwatch exit probe + heap ring) | Overwatch 2 / Battle.net (Steam id 2357570, "overwatch" or "battle.net" in title/path, overwatch.exe) |
| env.MADEIRA_GDIP_PROBE (GDI+ probe) | Batman: Arkham Asylum (Steam id 35140, "arkham asylum", BmLauncher.exe) |
| env.MADEIRA_TLS_PROBE | Raft (Steam id 648800, title "Raft", raft.exe) |
| env.MADEIRA_HALO_EXIT_RING | Halo MCC (Steam id 976730, "master chief", mcclauncher.exe, mcc-win64-shipping.exe) |
The owner game gets nothing exported, so it keeps the engine default (on). A line in madeira.cfg or the game's own config (Raft's retest config has `env.MADEIRA_TLS_PROBE = 1`) is exported later in WineProcessBridge.m and still wins. A launch with no library game, the Desktop, or a store program (steam.exe, Epic, GOG, EA, Ubisoft) with no app id keeps every probe on, as before. Keys exported as 0 are cleared at the next launch (static set), so one game's 0 never reaches the next.
Catalog rows for the five keys now say default 0 plus the scope; one new row env.MADEIRA_GAME_ONLY_PROBES.

## Off switch
`env.MADEIRA_GAME_ONLY_PROBES = 0` (madeira.cfg): every game gets every probe, as in 181.

## Not done
- ind-probe: not touched. It is a madeira.cfg key (not env), the 181 catalog already says "Default off", and 181 lists set `ind-probe = 0`. Whether the 181 C default is still 1 is unchecked (C source not in the package).
- RAWINPUT_PROBE and WILD_EXEC_PROBE (general log probes, not tied to one game) are left on.
- Steam client (Dock) sessions with no app id keep the probes on for whatever game they start.
- Whether the probes cost frame time on other games is unproven (audit E088/E106/E137); this change removes the cost, it does not measure it.

## Online (rule 14)
Searched Wine/Proton for per-game diagnostic probe defaults; nothing relevant found (generic Wine debug-channel pages only). PRs: this is Madeira-local app logic, no upstream counterpart; no Wine/FEX/DXMT PR touches these Madeira-only probes.
