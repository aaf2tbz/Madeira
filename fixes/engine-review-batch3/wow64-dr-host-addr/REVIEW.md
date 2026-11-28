# Review: wow64-dr-host-addr (E012)

## Self-review
- Read: WOW64/Module.cpp LoadStateFromWowContext Dr block (:628-683), GuestWindow (:305-343), InvalidateGuestCodeRange (:1051-1053), InvalidationTracker.h:29-40 and the window clip in InvalidationTracker.cpp:1224-1233, the frontend breakpoint check Frontend.cpp:101-111, InvalidateAlignedInterval :595-640 (the filter now sees host addresses, which is what XIntervals holds).
- All 8 call sites are wrapped. A zero Dr is still excluded by the existing `Context->DrN &&` / `State.Dr[N] &&` guards, so ToHost(0) never reaches the "address 0 = everything" branch.
- The switch is a cached function-local static, the same pattern as MadeiraWowX87Flags (:566-572), which this function already calls.
- Overlap: no pending-prs patch touches lines 570-690 of WOW64/Module.cpp. Checked: bo3-null-call-trace, bo3-ring-at, fex-skip-reserve-track, fex-wow-rax-zext, wow64-hot-smc-check and x87-flags touch this file, but at other lines. pending-prs/dr-pass is ARM64EC only.
- Applies cleanly: YES, no fuzz. Checked on pristine, on the batch 1 + 2 tree (all2), and stacked with mono-seqlock-fence and wow64-jit-inval in either order. pending-prs/fex-wow-rax-zext (FEX-relative paths) still applies on top.
- Host check: `clang++ -std=c++20 -fsyntax-only -Wall -Wextra` on an extract made of the real GuestWindow namespace, the new MadeiraWowDrHostAddr, and the whole patched Dr block, with stub Context/State/tracker types. It passes (the one warning is about a constant unused in the extract). NOT checked: the full file (needs mingw + FEX headers). The extract is at scratchpad/hostcheck-er/e012.cpp.

## Laptop compile: pending

## Second review: pending
