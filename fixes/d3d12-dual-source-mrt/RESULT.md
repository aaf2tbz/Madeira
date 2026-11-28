# RESULT: d3d12-dual-source-mrt

Checked on the Linux laptop against 0.2.180-og.

## Compile: PASS
Applies cleanly alone, and after d3d12-residency-noop and cyberpunk-newbuffer-probe (offset 6, no collision). madeira_d3d12.c: arm64ec-w64-mingw32-clang -fsyntax-only -O2 -Wall with build-pe.sh's include dirs, before and after all three: the same 3 old unused-function warnings, no errors, nothing new. ConfigCatalog line added.

## Review: PASS
- With the fix on (cfg d3d12-dual-source-fix, default 1): for more than one real RTV format, the pixel shader is not compiled for dual-source and every SRC1 factor (RT0 too) becomes its first-source twin; for a single RT nothing changes except RT1+ (where Metal would abort). Wrong blending is possible in that undefined case, but no process abort. Logs 8 lines max.
- Off: d3d12-dual-source-fix = 0 (read once).
