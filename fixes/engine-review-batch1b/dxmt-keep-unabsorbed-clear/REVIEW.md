# REVIEW: dxmt-keep-unabsorbed-clear

## Self-review
- File: `dxmt/src/dxmt/dxmt_context.cpp` only. There are two hunks in `checkEncoderRelation`, lines 1771-1790 and 1798-1815.
- Applies cleanly: yes.
  - `patch -p1 --dry-run` passed on a pristine 0.2.180 copy.
  - It also applies on top of d3d9-texmem-full, because the two touch different files.
- Overlap: no pending-prs patch touches dxmt_context.cpp. I grepped every `*/*.patch` and `*/*.diff` header in pending-prs/, and part7b also says "no folder touches" it.
- Compared to gamesir 0ff0b5c:
  - Same rule: retire a plane bit only inside the `Load` check, and `break` on a colour attachment that is not `Load`.
  - Added: the `MADEIRA_DXMT_KEEP_CLEAR` switch, which restores the old drop.
- Checked that `break` leaves the `while` loop and reaches `return hasDataDependency(latter, former) ? ...` (1943). A clear on an attachment the pass writes is a dependency, so the clear stays ordered before the pass. This is inferred from the fence logic, not run.
- Checked the merge path (1883-1895) as the review asked. The signature check at 1971-2027 needs r1 to be `Load`, so a folded clear is never overwritten there. No change.
- Host check:
  - `clang++ -std=c++20 -fsyntax-only -DDXMT_PAGE_SIZE=4096` with `-Idxmt/include -Idxmt/include/native/windows -Idxmt/include/native/directx -Idxmt/src -Idxmt/src/util -Idxmt/src/dxmt -Idxmt/src/winemetal -Idxmt/src/airconv -Idxmt/libs`. Result: 0 errors, 0 warnings on the patched file.
  - The same with `-DDXMT_MADEIRA=1`: also 0 errors.
  - Pristine: also 0 errors.
  - Not checked: a real mingw/arm64ec/iOS build, and any behaviour at runtime.

## Laptop compile: pending

## Second review: pending
