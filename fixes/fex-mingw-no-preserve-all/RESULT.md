# RESULT: fex-mingw-no-preserve-all

Checked on the Linux laptop against 0.2.180-og.

## First question: KEEP (we are exposed), not DROP
No configure log or CMakeCache.txt exists in the 0.2.180 native outputs (only the built FEX .a files). So I re-ran FEX's own test: the same check_cxx_source_compiles snippet (`-std=c++11 -Wattributes -Werror=attributes`) compiles with llvm-mingw 20260421's arm64ec and aarch64 clang (22.1.4). 22.1.4 is not below CLANG_MINIMUM_VERSION 22.1, so the 0.2.180 build takes the "Has clang::preserve_all" branch: FEX_HAS_PRESERVE_ALL_ATTR=1 and HostFeatures.SupportsPreserveAllABI = 1 (HostFeatures.cpp:560, nothing in our tree overrides it). (Inferred from the same compiler, not from the PC's log.)

## Compile
Applies to FEX/CMakeLists.txt (patch -p1 in FEX/). CMake is not installed here, so the configure was not run.

## Review: PASS WITH NOTES
- On MinGW (ARM64EC and WoW64 modules) preserve_all is now always off unless -DMADEIRA_FEX_MINGW_PRESERVE_ALL=ON; non-MinGW builds unchanged.
- Side effects: SupportsPreserveAllABI becomes false, so x87/ABI helper calls spill and fill all registers (small cost), and -fno-asynchronous-unwind-tables is no longer added for MinGW (unwind tables come back; bigger DLLs, possibly different crash unwinding). Watch golden games after the rebuild.
- That any of our games hits the frame bug is unproven (README).
