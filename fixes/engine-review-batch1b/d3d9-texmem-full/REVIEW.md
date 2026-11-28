# REVIEW: d3d9-texmem-full

## Self-review
- Files: `dxmt/src/d3d9/d3d9_texture_mem.hpp`, `dxmt/src/d3d9/d3d9_device.cpp` (GetAvailableTextureMem only), and a new `tests/host/check-d3d9-texmem.py`. The patch was made with `diff -ruN` because of the new file.
- Applies cleanly: yes.
  - `patch -p1 --dry-run` on pristine copies of the 0.2.180 files passed.
  - A real apply on those copies came out identical to my b tree (checked with diff).
- Overlap: only d3d9-draw-trace (hunks at 2904, 7504, 7531) and d3d9-tex-trace (1, 2890, 2975, 7097) touch d3d9_device.cpp. Both are already in 0.2.180, and neither touches 1842-1880. No patch touches d3d9_texture_mem.hpp.
- Switch: `env.MADEIRA_D9_TEXMEM_FULL`. "0" is the old behaviour and "1" is the new one, both parsed explicitly; unset or any other value means the default (new). It is read once. This key was renamed from MADEIRA_D9_TEXMEM_HALF to follow FIX-BRIEF rule 3. The host test checks the parse text in the device.
- Old behaviour: with `halve_unified = true` (the value "0") the helper gives exactly the old results. The host test checks this on a 378-case grid.
- Host test: `python3 -I tests/host/check-d3d9-texmem.py` shows all PASS. It builds with c++ -std=c++17 -Wall -Wextra -Werror and ASan/UBSan. On pristine it fails (3 FAIL).
- Host syntax check of d3d9_device.cpp: `clang++ -std=c++20 -fsyntax-only -ferror-limit=0 -DDXMT_PAGE_SIZE=4096`, with the dxmt include dirs.
  - On Linux it cannot be clean: 76 errors, all missing user32/kernel32 APIs (DEVMODEW, SetWindowPos, Sleep...).
  - The error set is identical for the patched and pristine files.
  - The function body is really compiled: the patched .cpp with the pristine header gives "no matching function for call to 'available_texture_mem_bytes'" at 1882. With the new header that error is gone.
  - Not checked: a real mingw or iOS compile.

## Laptop compile: pending

## Second review: pending
