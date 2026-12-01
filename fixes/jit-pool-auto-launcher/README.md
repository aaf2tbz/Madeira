# jit-pool-auto-launcher: the automatic bigger-pool lines skip NOCOPY for launcher-type programs (for build 184)

Thread "Limit game-only probes to their games", Dec 1 2026. From plans/stale-audit-2026-11-30.md section 5 item 2 (clash 1), Cameron OK'd. Base: source/madeira-0.2.181. Swift only (LibraryBCD.swift, Library.swift one call line, ConfigCatalog.generated.swift one row). NOT compiled, NOT device-tested.

## Evidence
pending-prs/cyberpunk-strip-nocopy/README.md: 0.2.181 iPad, config with `pool-split = 1` + `env.MADEIRA_X64_IMAGE_NOCOPY = 1` written by JITPoolAuto ("# Added by Madeira: this game ran out of JIT memory"): `[crash-report] ... exception 0xc0000005 ... PocoFoundation.dll+0x27cfe ... process redprelauncher.exe`, read of 0x4. With NOCOPY removed and the pool lines kept: intro video, JIT pool 896 MB (iPad, Nov 29). The cause of the fault is not proven.

## Change
`JITPoolAuto.apply(windowsPath:title:program:)` gets the entry's `launchRelativePath`. If the program name contains "launcher" or is redprelauncher.exe / playgtav.exe, only `pool-split = 1` is added, NOCOPY is not. Everything else is unchanged: other games still get both lines (Slay the Spire 2, Satisfactory). steam.exe and battle.net.exe are NOT in the list: Dock Steam starts run steam.exe and those are the games NOCOPY was added for. Log: `[jit-pool-auto] <title>: its program (...) is launcher-type; pool-split only, no NOCOPY`.

## Off switch
`env.MADEIRA_JIT_POOL_AUTO_LAUNCHER = 0`: both lines for every game, as in 181. The existing `env.MADEIRA_JIT_POOL_AUTO = 0` still turns the whole auto-writer off.

## Not done
- Does not remove a NOCOPY line already in a config (that is pending-prs/cyberpunk-strip-nocopy).
- A Steam game started through its launcher by Steam (Start with: Steam) has the game exe as launchRelativePath, so it is not caught; unproven which other games that applies to.
- The audit's A/B per launcher list (rockstar-launcher, battle-net, steam-big-picture, garrys-mod) is not run.

## Online (rule 14)
Nothing upstream: JITPoolAuto is Madeira-only app code. No Wine/FEX/DXMT PR applies.
