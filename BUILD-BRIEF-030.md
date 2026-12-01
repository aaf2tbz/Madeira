# BUILD BRIEF: 0.3.0 PRIVATE TEST (Wine Linux engine), from the laptop (Dec 1)

**Private test only.** Never in a public build until Zagrios answers voile-lkd#30. Not in the normal 184 player build unless Cameron says so.

0.3.0 = 0.2.183 + the Wine Linux engine by **@twentyrru** (github.com/User-8753102/madeira-linux, branch wine-linux-0.2.180 @ 7226622, which includes tag 0.2.180-eac). One script, 1 step. Version 0.3.0, build 300.

## 0. Get it
`git fetch origin fix/build-0.3.0 && git worktree add ../build-0.3.0 origin/fix/build-0.3.0`

## 1. Apply (on a copy of the 0.2.183 source)
`./apply-delta-0.3.0.sh "<0.2.183 source root>"`
- Same rules as before: --fuzz=0, a step that is already in is skipped, anything else stops the script.
- It works on your 36-step 183 and on the 37-step fix/build-0.2.183 head (tested on both: ok).
- Sets MARKETING_VERSION = 0.3.0 and CURRENT_PROJECT_VERSION = 300.

| # | step | off |
|---|---|---|
| 01 | Wine Linux engine merged onto 183 (details below) | build WITHOUT the MADEIRA_OBELISK_* settings |

### How it was merged
- The fork's base is byte-identical to our 0.2.180-og (checked on Library, ContentView, virtual_ios.c and StikJITHelper).
- The fork's engine commits (0.2.180..7226622, minus the DLL farm, restored binaries, macOS build scripts, README and version) were 3-way merged onto 183 with git. The only conflicts were version lines.
- Not taken: `obelisk/` (the Obelisk iOS sources, 315 files; that is source for the prebuilt frameworks, not part of the app build), build/windows-runtime, tools/build/*, build/rppairing-ios, d3d12/libmetalirconverter.dylib, madeira_d3d12.dll.source.
- Laptop additions (from the parked 182 review):
  - `LibraryEntry.runsOnWineLinux` needs `ObeliskLinuxSession.bundledInThisBuild`. A game set to Linux, opened in a build without the engine, runs on Wine iOS.
  - The runtime feed now points at camhoc/Madeira main (runtime/linux-runtime.json). It was the fork's repo. Until that file is on main, the fetch fails and the pinned Voile v26.3.0-25 + SHA-256 in LinuxRuntimeInstaller.swift is used.
  - A THIRD-PARTY-NOTICES section credits @twentyrru, Zagrios (Obelisk, voile-lkd, Neptune, Voile) and FEX.

### Fall Guys
- The Engine picker is shown for **every Epic game** in a bundled build, so Fall Guys (Epic) can be set to Wine Linux now. It starts the program Epic's manifest names (`record.launchExe`), exactly as any Epic game without a `wineLinuxEpicProgram` entry.
- **No mapping entry was added.** Its Epic app name and the right EAC program could NOT be proven: there is nothing in the fork or our tree, and public sources only show community reports. Game exe: FallGuys_client_game.exe. EAC starters reported: FallGuysEACLauncher.exe, RunFallGuys.exe. I did not guess one.
- The first run logs `[obelisk-linux] play <appName> program=<exe>`. Send that line. If Epic's program is not the EAC starter, the entry is a one-line add next to "Sugar" (Rocket League) in Library.swift `wineLinuxEpicProgram`.
- Steam Fall Guys: Wine Linux starts Epic games only ("Wine Linux starts Epic games only for now."). Steam would be new engine work, not a mapping.

## 2. Bundle the engine (Xcode build settings or env, read by tools/obelisk/bundle-core.sh)
From the fork's release **0.2.180-eac** (github.com/User-8753102/madeira-linux/releases/tag/0.2.180-eac). Check the SHA-256s:

| download | size | sha256 | setting (unzip / untar first) |
|---|---|---|---|
| ObeliskCore-0.2.180-eac.framework.zip | 1886779 | 1a38fc75411d69cdaa01c6dbc1bf3d9738eb7e2c7a121cc5b0dcdf199940f680 | `MADEIRA_OBELISK_CORE_FRAMEWORK` = the ObeliskCore.framework folder (needs ObeliskCore + Info.plist) |
| obelisk-guestfiles-0.2.180-eac.tar.xz | 37831544 | 3742482031fb570fd7865caf6df59bce0563f43da7856a8866c6bc38666cd4aa | `MADEIRA_OBELISK_GUESTFILES` = the obelisk-guestfiles folder (needs runtime-id.txt and wine/bin/wine) |
| DXMTNative-0.2.180-eac.framework.zip | 9882056 | eed0ec5d326c180fa69014bd1660d240810b7c9aed0adfc23612c7033fa3ebf8 | `MADEIRA_OBELISK_DXMT_FRAMEWORK` = the DXMTNative.framework folder. Optional, but games need it: without it only the probes run |

- **All three are needed for games.** That adds about 50 MB to the IPA.
- The Voile runtime (about 506 MB) is downloaded in the app (Settings > Runtimes > Wine Linux).
- integration/ObeliskCore is unchanged from the fork, so the 0.2.180-eac frameworks match it.

**Off switch:** build without `MADEIRA_OBELISK_CORE_FRAMEWORK` and `MADEIRA_OBELISK_GUESTFILES`. bundle-core.sh then removes any old copies, `ObeliskLinuxSession.bundled` is false, the Engine picker is hidden and every game runs on Wine iOS. This is a build-time switch; there is no runtime env key for it.

## 3. Rebuilds
- App only (Swift + DonorPool.m + the bridging header).
- No ntdll-unix, Wine PE, FEX, DXMT, Mesa or d3d12 changes. ConfigCatalog: no new keys.

## Checked on the laptop
- Apply: ok on a fresh 36-step and a fresh 37-step 183. The result equals the reviewed tree apart from the version lines.
- Swift whole-app typecheck: 0 new errors (only Squeeze).
- Host tests:
  - check-linux-loading and check-linux-swap: PASS (run with Linux swiftc through an xcrun stand-in).
  - check-hardware-input: PASS.
  - check-linux-runtime: NOT run. It needs the 506 MB Voile archive.
- Segment size: DonorPool.m adds 3 statics (24 bytes). There are no static arrays and no native changes.
- Review: REVIEW-030.md. An independent reviewer found 2 must-fix items (4 input paths from 182 skipped the engine; the voile-lkd licence check) and 3 should-fix notice gaps; all are fixed and re-checked.

## NOT checked
- App build, device runs, the frameworks themselves (prebuilt, from the fork's release).
