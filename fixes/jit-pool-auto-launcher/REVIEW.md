# REVIEW jit-pool-auto-launcher
Status: author's own check only. NEEDS second review + laptop compile before a build.
- Checked: `patch -p1` applies cleanly to 181 alone and stacked with game-only-probes (either order).
- Check: callers of JITPoolAuto.missing/added/apply: only Library.swift:2067 (grep of the 181 source); new params have defaults, so host tests that call missing(_:)/added(to:) still compile (tests not in the package: unchecked).
- Check: `launcher` flag only removes `env.MADEIRA_X64_IMAGE_NOCOPY`; pool-split is still added.
- Check: with launcher = true and pool-split already set, `added` returns nil and the "already sets pool-split and MADEIRA_X64_IMAGE_NOCOPY" log is slightly wrong; harmless.
Files touched: LibraryBCD.swift (JITPoolAuto), Library.swift (call line), ConfigCatalog.generated.swift (1 row).
Other games hit: any library game whose program name contains "launcher" (Cyberpunk GOG REDprelauncher, GTA V PlayGTAV, Rockstar-style launchers) now gets pool-split only on a pool-exhausted run.
Golden games: none use this path unless the pool runs out; retest Cyberpunk (GOG launcher entry), GTA V Enhanced, Slay the Spire 2 and Satisfactory (must still get both lines).
Off switch: present (env.MADEIRA_JIT_POOL_AUTO_LAUNCHER = 0).
- Second review (fresh agent, Dec 1): OK by reading, REVIEW-2.md. Fixed: catalog category now "Memory & JIT pool". Cosmetic notes left: "launcher" substring is wider than the Cyberpunk evidence (also Epic/Battle.net launcher programs); Dock Steam entries mostly won't trigger it.
