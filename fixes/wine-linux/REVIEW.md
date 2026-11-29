# wine-linux pack (Wine Linux engine by @twentyrru) - PRIVATE TEST BUILD ONLY, NOT 0.2.181, NOT PUBLIC
Source: github.com/User-8753102/madeira-linux branch wine-linux-0.2.180 (commit 7226622), base = Madeira 0.2.180. GPL-3.0-or-later. Credit @twentyrru; Zagrios (voile-lkd, Neptune, Voile runtime), FEX-Emu, Obelisk in THIRD-PARTY-NOTICES.
Contents: new-files/ (6 Swift files, tools/obelisk, integration/ObeliskCore, runtime json), shared-files.patch (hooks in 12 Swift files + DonorPool.m + bridging header, diffed against source/madeira-0.2.180), pbxproj.patch (file refs + "Bundle optional Obelisk core" phase; hand-merge, our pbxproj has other changes).
Binaries (not in this folder): release 0.2.180-eac of that repo: ObeliskCore 1.9 MB, DXMTNative 9.9 MB, guestfiles 37.8 MB. SHA-256 checked OK against the release SHA256SUMS (eed0ec5d.., 1a38fc75.., 37424820..). Bundle through MADEIRA_OBELISK_CORE_FRAMEWORK / _GUESTFILES / _DXMT_FRAMEWORK.
Off switch: engine only appears when ObeliskLinuxSession.bundled (framework present); players choose Engine per game (default Wine iOS). Leave the three env settings unset = no change.
TO DO before use: (1) repoint LinuxRuntimeInstaller.feed to camhoc/Madeira runtime/linux-runtime.json; (2) copy THIRD-PARTY-NOTICES/credit; (3) laptop compile check + second review; (4) hand-merge hooks in Library.swift, ContentView.swift, GamepadInput.swift if our local changes overlap; (5) test Rocket League on iPhone and iPad; (6) public build only after Zagrios answers voile-lkd#30.
Not verified: compile, rebuild from patches, any device run by us.

## Cameron Nov 29 10:14 AM: "we can do a public release, he's fine with it"
"He" not named: dev (@twentyrru) or Zagrios? Only Zagrios's own exception covers his GPL code (voile-lkd, Neptune) with Metal Shader Converter; the dev's OK does not. Public ship allowed once Cameron confirms Zagrios agreed (ideally his reply on voile-lkd#30 or a message from him). Until confirmed, private test build only.

## Nov 29 10:15 AM: Cameron says Zagrios confirmed on a Discord call
"He" = Zagrios. Public release is allowed. Evidence = Cameron's word (verbal call, nothing written seen by us). Still do: ask Zagrios/dev to put the exception in writing on voile-lkd#30 or LICENSE-EXCEPTION, and credit Zagrios in notices. Build thread may include Wine Linux in the next PUBLIC build after the laptop compile check, second review and iPhone/iPad Rocket League test.
