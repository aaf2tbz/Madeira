# REVIEW game-only-probes
Status: author's own check only. NEEDS second review + laptop compile before a build.
- Checked: `patch -p1` applies cleanly to source/madeira-0.2.181 alone and stacked with jit-pool-auto-launcher (either order).
- Check: LibraryEntry has steamAppID: Int?, steamID: Int?, desktop: Bool?, relativePath, launchRelativePath, title (Library.swift:272-400, 687). `entry.steamAppID ?? entry.steamID` is Int?.
- Check: MadeiraConfig.flag("MADEIRA_GAME_ONLY_PROBES") defaults true when unset.
- Check: the cfg/game env export in WineProcessBridge.m (~2460-2580) runs later in the same launch and uses setenv overwrite=1, so a cfg `=1` beats our `0`. Confirm no launch path exports before GameOnlyProbes.apply and reads probe env earlier.
- Check: catalog is generated; the 5 rows' defaultValue changed to "0" by hand. Confirm no UI/test uses defaultValue to decide a line is "default" and rewrites configs.
- Check: `private static var exportedOff` is only touched on the launch worker (single launch at a time).
Files touched: LibraryBCD.swift (new enum), ContentView.swift (2 call lines), ConfigCatalog.generated.swift (6 rows).
Other games using the probes: Overwatch 2, Battle.net, Batman Arkham Asylum, Raft, Halo MCC (keep them). RE4 page names TLS_PROBE (its own config line, if set, wins).
Golden games to run: Stardew, Undertale, Silksong, Satisfactory (must start the same; probes only log). Retest: Raft (tls-probe lines present), Halo MCC (halo-mcc-exit-ring lines), Batman Arkham Asylum launcher ([gdip-probe]), OW2/Battle.net ([ptr-origin]/[exit-probe]); and one other game: log shows `[game-only-probes] ... off for this game`, no [tls-probe]/[ptr-origin] lines.
Off switch: present (env.MADEIRA_GAME_ONLY_PROBES = 0).
- Second review (fresh agent, Dec 1): OK by reading, REVIEW-2.md. cfg/game env override confirmed (WineProcessBridge.m:2543, :2568). Note: any path containing "battle.net" keeps the Overwatch probes on (loose owner match, harmless).
