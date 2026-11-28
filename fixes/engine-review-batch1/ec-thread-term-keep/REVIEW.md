# ec-thread-term-keep: review

## Self-review
- Base: the scratch 0.2.180 source `src/Madeira/FEX`, which part1 says equals the FEX base plus build/fex-patches 0001-0027 (part1-fex.md:5).
- Applies cleanly: yes. `patch -p1 --dry-run` from a Madeira-root copy of the pristine `FEX/Source/Windows/ARM64EC/Module.cpp` gives no offset and no fuzz. It also applies to the scratch `fexship` tree, which has the queued fh6-smc-block, playport and wow-rax-zext on top: offset 4, no fuzz.
- Overlap with pending-prs that touch ARM64EC/Module.cpp:
  - fh6-smc-block: hunks at 74 and 1872.
  - fex-skip-reserve-track: hunks at 240, 1541 and 2069.
  - dr-pass: 2396.
  - halo-mcc-exit-ring and sigbus-diag: 1679, 616, 1974 and 2272. These two are already in the tree (0025/0026).
  - None of these is near ThreadTerm (3812-3905). l1-null-guard, fex-playport-split-mono and fex-wow-rax-zext do not touch this file.
  - crashmailer-exit-probe-2, which is already in the tree, wrote the TEB+0x1710 block-ring clear. The keep path returns before it, and that is correct, because the ring is not freed on this path.
- Checked by reading:
  - IosSweepUnregisterThread is declared under FEX_IOS_HOST (Module.cpp:294).
  - The keep path holds no lock when it calls IosSweepUnregisterThread. ThreadCreationMutex is taken only for the lookup and is released first.
  - `CPUArea` is valid at that point (after the Err check).
  - `Threads` and the find-by-uint64 TID are used the same way as at 3850.
  - getenv in a function-local static lambda: the same pattern is used at runtime in BTCpu64IosGuestContext (Module.cpp:2985).
- Host check: clang++ 18 and g++ `-std=c++20 -fsyntax-only` passed on the new helper plus the whole patched ThreadTerm, extracted verbatim from the patched file, with stub declarations for the Windows and FEX types (scratchpad/hostcheck/ec_stub.cpp). The only warning is a stub artifact in unchanged code (`delete[]` on my `void*` stub). It was not compiled for iOS or arm64ec-mingw, and nothing was run.
- Trade-off left open (see README): a kept victim pins the code generation it holds.

Laptop compile: pending

Second review: pending
