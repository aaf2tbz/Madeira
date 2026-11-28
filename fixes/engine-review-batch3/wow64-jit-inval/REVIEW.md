# Review: wow64-jit-inval (E013)

## Self-review
- Read: ARM64EC jit-inval (ARM64EC/Module.cpp:76, :1434-1444, :1872-1874), Core.cpp:158-162 and :1319-1324, InvalidationTracker.h:54-56 (NoFilter default false), InvalidationTracker.cpp:595-640, WOW64 BTCpuProcessInit (:1380-1500), the batch 1 wow64-hot-smc-check patch, and pending-prs/fex-wow-rax-zext.
- Design: one flag (FEXCore's existing `FEX_MadeiraJitInvalCheck`) drives both halves, as on ARM64EC. No new static. It is set once in BTCpuProcessInit after CPUFeatures.emplace, before any guest block is compiled.
- Default OFF ("1" turns it on), as the finding asks. Old behaviour with it off: the flag stays 0 (Core.cpp default) and NoFilter is false, which is the old 3-argument call exactly (the 4th parameter defaults to false, InvalidationTracker.h:56).
- Overlap: batch 1 wow64-hot-smc-check inserts right after InvalidateGuestCodeRange and in the hot-SMC block of BTCpuProcessInit. pending-prs/fex-wow-rax-zext inserts after `Context::HandlerConfig.emplace`. This patch keeps away from both: the init goes after CPUFeatures.emplace, and hunk 2 uses 2 context lines (with 3 it needed fuzz 1 on the batch 1 tree).
- Applies cleanly: YES, no fuzz. Checked on pristine, on the batch 1 + 2 tree (all2), and stacked with mono-seqlock-fence and wow64-dr-host-addr in either order. fex-wow-rax-zext still applies on top.
- Host check: `clang++ -std=c++20 -fsyntax-only -Wall -Wextra` on an extract (the extern declaration, the patched InvalidateGuestCodeRange override, the init block) with stub types. It passes. NOT checked: the full file. The extract is at scratchpad/hostcheck-er/e013.cpp.
- Known cosmetic: the shared tracker's forced-removal log text names MADEIRA_EC_JIT_INVAL (see README). Left unchanged.

## Laptop compile: pending

## Second review: pending
