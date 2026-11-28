# fex-mingw-no-preserve-all (WRITTEN Nov 28 by fork deep scan; not compiled; FIRST CHECK BELOW)

What: FEX/CMakeLists.txt:275-288 turns on clang::preserve_all for the MinGW (ARM64EC/WoW64 DLL) build
whenever clang >= 22.1. This patch turns it off on MinGW, as hitori-chan's GE fork does.

Credit: hitori-chan/proton-ge-custom commit 592688a72782 ("protonprep: our Wine and FEX fixes for aarch64
hosts with 16K pages"), file patches/fex-m3/0005-CMake-no-preserve_all-on-MinGW.patch. Patch is to FEX (MIT).
Their words: clang "(23.1 included) sizes a Windows AArch64 preserve_all frame without the 8-byte pad ...
the x87 handlers that call normal-ABI code (FYL2X, F2XM1, FSIN, FATAN...) return with x19 or x27 replaced
by a local" - seen as Grim Dawn's 64-bit exe stuck on its loading screen.

FIRST CHECK (decides if this matters at all): the FEX arm64ec configure output of the 0.2.180 build
(build/fex-arm64ec/build.sh, llvm-mingw-20260421). If it says "Ignoring broken clang::preserve_all support",
we are not affected and this can be dropped. If it says "Has clang::preserve_all", every x87 transcendental
op in a 64-bit ARM64EC game may corrupt a callee-saved register (unproven for any of our failing games;
no log line ties it to one).

Off switch: build flag -DMADEIRA_FEX_MINGW_PRESERVE_ALL=ON gives the old behaviour. Cost: x87 helper calls
spill/fill more registers (small speed loss).
Applies: cd Madeira/FEX && git apply fex-mingw-no-preserve-all-1.patch (git apply --check passed, 0.2.180 tree).
