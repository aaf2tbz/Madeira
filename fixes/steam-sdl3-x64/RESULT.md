# RESULT: steam-sdl3-x64

Checked on the Linux laptop against 0.2.180-og.

## Compile
NOT built here: build.sh clones SDL from GitHub (network) and needs cmake and ninja, which the laptop does not have (installing them needs Cameron's yes). llvm-mingw 20260421 for Linux is installed, so a Linux build should work once those are in place (README says the cloud built it on Linux with the same toolchain).

## Review: PASS WITH NOTES
- Source is pinned by full commit SHA (b1362f8a427b...), and the script checks HEAD equals it after checkout: that is a content check, so no separate checksum is needed.
- Output and notices: SDL3.dll (x86-64, as README says, not ARM64EC despite the arm64ec-windows folder name) and sdl3-notices.txt with SDL's LICENSE.txt. The notices row (zlib, unmodified upstream) is correct.
- An existing work/src clone that lacks the commit (no fetch) fails at checkout: re-clone by deleting build/sdl3/work.
- Any x64 program that loads SDL3.dll by name and does not ship its own will now get this one from system32. Games that ship their own load theirs first.
- Off switch: none in code; remove the DLL. Not device-tested.

## Built on the laptop 2026-11-28T18:06Z (Cameron's yes for cmake/ninja)
cmake 4.5.1: https://github.com/Kitware/CMake/releases/download/v4.5.1/cmake-4.5.1-linux-x86_64.tar.gz sha256 83b71181fb62b4fe8f26067a9321448572e7a43bd04ff6c7f54a24c33698f16d (matches Kitware's cmake-4.5.1-SHA-256.txt and GitHub's asset digest)
ninja 1.13.2: https://github.com/ninja-build/ninja/releases/download/v1.13.2/ninja-linux.zip sha256 5749cbc4e668273514150a80e387a957f933c6ed3f5f11e03fb30955e2bbead6 (matches GitHub's asset digest)
Installed to ~/.local/opt, linked in ~/.local/bin, no sudo. SDL source: https://github.com/libsdl-org/SDL.git (blobless clone), checked out at the pinned b1362f8a427b32e01df19b48c8dd4b6599d6cc6d = release-3.4.0-98-gb1362f8a4 (the script's own HEAD check passed).

## Compile: PASS
build.sh, unchanged, with LLVM_MINGW = the Linux llvm-mingw 20260421 (same release as the macOS one the script names): SDL3.dll 2,993,152 bytes, PE32+ x86-64 DLL, 1270 SDL_ exports, imports only system DLLs (KERNEL32, USER32, GDI32, ADVAPI32, SETUPAPI, ole32, OLEAUT32, SHELL32, IMM32, VERSION, WINMM, api-ms-win-crt-*). sha256 8933401259feb0c45f1a7cc3cb8dffa21091d85f39a2a3212971161c4f430bd1 (first build).
Not reproducible byte-for-byte: a second clean build differs in exactly 2 bytes, the PE TimeDateStamp (header + export directory); everything else is identical. So the macOS build should match apart from that too (same llvm-mingw release; not proven). To get one stable hash, link with `-DCMAKE_SHARED_LINKER_FLAGS=-Wl,--no-insert-timestamp` (lld), then the sha256 can be pinned.
The DLL is NOT committed (build output, gitignored); it is on the laptop at ~/src/sdl3-work/out/ with sdl3-notices.txt.

## Review: PASS (notes above and earlier unchanged). Not device-tested.

## Fresh review for 184 (laptop, Dec 1): PASS WITH NOTES, now 184 step 08
- **In 184:** step 08 on fix/build-0.2.184 adds build/sdl3/build.sh, the notices row and .gitignore. The PC must run build.sh before the app build.
- **Change:** build.sh now links with `-Wl,--no-insert-timestamp`.
  - Two clean Linux builds are byte-identical: 2,993,152 bytes, sha256 bb0520af49b08429976e1e2437eea4efbac3dc2f8ac582750e784cf16329cc44 (llvm-mingw 20260421, SDL at b1362f8a4).
  - The macOS llvm-mingw of the same release should match, but this is not proven. Compare the hash.
- **Source:** pinned by full commit, and the script checks HEAD. It still clones from GitHub (network), so no tarball hash is needed. SDL is unmodified.
- **Notices row:** correct. SDL 3 is zlib, unmodified, and not committed as a binary; the licence is staged as sdl3-notices.txt. It sits after the DXVK row.
- **Farm (183 WineProcessBridge.m ~2851-2890):**
  - Every file in arm64ec-windows is linked into the prefix's system32 each session, so SDL3.dll reaches system32 next to dockhost.exe.
  - The bundle's arm64ec-windows is a folder reference in the Xcode project (pbxproj A2000080), so the DLL is bundled without a project edit.
- **Notes:**
  - (1) As for every farm DLL, the link replaces whatever is at system32\SDL3.dll; older Madeira had nothing there.
  - (2) In an ARM64-native (aarch64) session, the cross-link pass also links it into system32. A native ARM64 program that loads SDL3.dll by name from system32 would get c000007b instead of c0000135; it fails either way.
  - (3) Any x64 program without its own SDL3.dll now gets this 3.4.0 one by name. Wine Mono's FNA carries its own copy, so check that a Wine Mono/FNA game still starts.
  - (4) It adds about 3 MB to the IPA.
- Not device-tested (row 61).
