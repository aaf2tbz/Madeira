# Laptop status (2026-11-29T05:39Z)

## Doing
Building Mesa KosmicKrisp on the laptop (step 1: host shader compilers, LLVM 18).

## Done
- Installed for Mesa (user OK): LLVM/Clang 18 dev, SPIR-V tools, meson 1.12.1 (venv), libdrm-dev
- xcrun stand-in for Linux: iOS links with xtool ld64.lld
- Nightly apply-all test scheduled 01:17 Denver
- Apply-all test + 04:55Z jobs (see FROM-LAPTOP.md)

## Left
- Mesa step 2: cross-build libvulkan_kosmickrisp.dylib for iOS
- Then: Mesa/KK side of the apply-all (kk-* and pp-kk-* patches), compile check

## Blocker
none (the script wants LLVM 21; trying 18 first)
