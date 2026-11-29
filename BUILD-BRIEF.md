# BUILD BRIEF: 0.2.181 test IPA (from the laptop, Nov 29)

One branch, one script. Everything here was checked on the laptop against a clean copy of the PC's
0.2.180 source ("Madeira Nightly 0.2.180 source/Madeira"); the PC does the build itself (macOS + Xcode).

## 0. Get it
`git fetch origin fix/build-0.2.181 && git worktree add ../build-0.2.181 origin/fix/build-0.2.181`
Contents: `apply-all-0.2.181.sh`, `build-0.2.181/` (steps.tsv, patches/, newfiles/, mesa/, pc-only/, already-in.tsv),
FINAL-MANIFEST.md (order + off switches), this brief.

## 1. Apply (one command, on a FRESH copy of the 0.2.180 source)
`./apply-all-0.2.181.sh "<fresh 0.2.180 source root>"`
- 177 patch files in ship order (steps.tsv). STRICT since 07:40Z: --fuzz=0, and each step is reverse-checked first: if it already reverse-applies it is SKIPPED and logged (never re-added); anything else that does not apply exactly stops the script. Log: `<root>/apply-all-0.2.181.log`.
- 10 steps already in 0.2.180 are not in the list (already-in.tsv). sigbus-diag's ntdll patch and token-secattr-empty were moved there (07:40Z: a fuzzy apply had duplicated them). pp-fork 0003 (dsound) and unity-vdcfg were refreshed so they apply at fuzz 0, with no content change.
- 7 new files (WCP import, RemoteRunStatus, SteamLayoutImport) are copied in; it refuses to overwrite.
- Mesa: 24 KosmicKrisp patches go to build/mesa-ios/patches as kosmickrisp-ios-0010 ... 0033 (build-kosmickrisp.sh applies them in name order).
- PC-only: DXVK 0003-0009 to build/dxvk/patches; vkd3d-proton 0006-0008 to build/vkd3d-proton/patches.
- Laptop check (07:40Z): on a fresh copy the strict script exits 0, applies 177, skips 0. A replay with `patch -R --dry-run --fuzz=0` before every step finds no other step already in, and a scan for partly present code finds no duplicate. Before this, the result matched the laptop's apply-all tree.
  That tree passed the whole-app Swift typecheck (only the old Squeeze error) and had the same host-test failures as clean 0.2.180.
- oversize-reserve-min-mb ships WITHOUT its ConfigCatalog.generated.swift hunk; step 2 regenerates that file.

## 2. Regenerate ConfigCatalog (PC or Mac, NOT Linux: Linux writes 395 of 1199 entries)
`python3 build/tools/gen-config-catalog.py` → app/Madeira/ConfigCatalog.generated.swift. FINAL-MANIFEST.md lists the 92 env keys the new patches read that the old catalog does not have.
Check afterwards that each of the 92 is in the file. Also: MADEIRA_VDCFG_PATH's default is now ON (vdcfg-path-default).

## 3. Fix markers
Run your `fix-markers.sh`. The laptop could not find it in the 0.2.180 source or on any branch, so it has not been run here.

## 4. Native rebuilds (what the patches touch; derived from the changed files)
- ntdll-unix (build/ntdll-unix: signal_arm64_ios.c, virtual_ios.c, thread_ios.c, server_ios.c, audio_null_ios.c, security.o from wine/dlls/ntdll/unix/security.c), win32u-unix, wineserver (incl. wine/server/completion.c).
- FEX, BOTH builds: iOS (build/fex-ios, with build/fex-patches/apply.sh: batch 2 fex-ios-apply makes the build run it) and ARM64EC/WOW64 (xtajit64 / Module.cpp, IosJitAlias.cpp, FEXCore).
- DXMT: every Windows DLL plus libdxmt / winemetal (32 files; xprobe-pe-block-checked needs ntdll-unix and DXMT rebuilt together).
- madeira-d3d12 (PE + iOS side; mad_kernels.metallib through xcrun).
- Wine PE, each architecture it ships for:
  - rpcrt4, dbghelp (batch 4; named build-modules.sh rebuild).
  - ntdll (heap.c, loader.c, unwind.c, signal_arm64ec.c). aarch64-windows ntdll fresh.
  - gdiplus fresh for aarch64-windows, as asked.
  - kernelbase, msvcrt, dsound, d3dx9_36 / d3dx10_43 / d3dx11_43, mmdevapi, msi, dwrite, gdi32, user32.
  - wine/libs/vkd3d hlsl.y (d3dcompiler / vkd3d-shader).
- arm64ec-acquire-release changes include/winnt.h, so EVERY arm64ec PE dll must be rebuilt. Otherwise the old plain-load macros stay in the old binaries.
- d3d9-emulated: keep an unstripped copy (for symbolication).
- Madeira Dock (madeira-dock/src/launch.c etc.).
- Mesa KosmicKrisp (build-kosmickrisp.sh). DXVK and vkd3d-proton (their build.sh).

## 5. Package
`tools/build/package-ipa.sh` (xcodebuild unsigned, ad-hoc codesign with Madeira.entitlements, zip Payload). Test IPA only: not shipped, not signed with a real identity.

## Script-only PC chores (no human step inside)
- `apply-all-0.2.181.sh`
- `build/tools/gen-config-catalog.py`
- `fix-markers.sh`
- `build/fex-patches/apply.sh` (run by build-fex-ios.sh)
- `tools/build/package-ipa.sh`
- engine batch 5: the repository variable MADEIRA_RPMALLOC_MIRROR; the rpmalloc mirror branch fix/rpmalloc-madeira-0.2.180 must stay.

## Checked on the laptop / not checked
- Checked:
  - Applies in this order.
  - Swift typecheck.
  - Host tests.
  - Mesa: all 24 KK patches build into libvulkan_kosmickrisp.dylib with 0 warnings.
  - DXVK 0001-0009 and vkd3d-proton 0001-0008 apply on the pinned commits (DXVK b1a1c99, vkd3d-proton 4522cc1).
  - Wine PE syntax compile of the touched files.
- NOT checked:
  - DXVK / vkd3d-proton compile.
  - The app build itself (Metal step).
  - Device runs.
  - ubisoft-farcry (Review FAIL, not included).

## Independent review notes (reported, not changed)
- app-review-bugs-all-2, stopped-offer-checks `isInstaller`: a plain substring match on the exe file name ("setup", "install", "unins", "redist", "dxsetup").
  - A real game whose exe name contains one of these never gets the "<game> Stopped" Get Help offer, for example "InstallationHelper.exe" or "SetupGame.exe". Only that offer is affected.
  - Off: env.MADEIRA_STOPPED_OFFER_CHECKS = 0.
- library-select: in Select mode a pinch can still mark a game. Minor.
- pp-unix-fixes: the new Playport STLUR block in ios_emulate_store_rel is dead code (the ml1231 check above it matches STLUR first). Harmless.
- Items reviewed only by their writer: see FINAL-MANIFEST.md (mostly the laptop's own: game-lists-merged, app-review-bugs-all-2, the small fixes, the test patches, the workaround6 port).
