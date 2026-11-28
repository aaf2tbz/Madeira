# Review: mono-seqlock-fence (E014)

## Self-review
- Read: the reader `IosMonoResolveRW` in both FEX modules (ARM64EC/IosJitAlias.cpp:228-251, WOW64/IosMonoBridge.cpp:73-96), the writer `ios_mono_alias_publish`/`ios_mono_alias_retire` (build/ntdll-unix/virtual_ios.c:5279-5313), and the caller Arm64.cpp:430.
- Fence placement: reader `__atomic_thread_fence(__ATOMIC_ACQUIRE)` between the field loads and the G2 load; writer `__atomic_thread_fence(__ATOMIC_RELEASE)` between the "-> even" bump and the field stores. First-publish and retire paths need nothing (release store after the fields / single bump).
- Overlap: batch 2 mono-teb-tsd touches IosJitAlias.cpp at its old lines 262-275. This hunk is at 239-245, and the two are kept apart. Batch 1/2 change virtual_ios.c near 5054-5101 and 5893; this hunk is at 5287. No pending-prs folder touches these lines (checked: patch headers in pending-prs/*/ that touch IosJitAlias.cpp, IosMonoBridge.cpp and virtual_ios.c).
- Applies cleanly: YES, no fuzz. Checked with `patch -p1 --dry-run` on pristine 0.2.180 copies. Also checked on the batch 1 + batch 2 tree (scratchpad/all2 copies; virtual_ios.c offset 160 lines), and together with wow64-dr-host-addr and wow64-jit-inval in either order.
- Host check: the three patched functions, extracted verbatim, compiled with clang 18 `--target=aarch64-linux-gnu -O2 -ffreestanding` against the real IosMonoBridge.h / ios_mono_bridge.h. Both compile with no warnings. Asm: the readers have `dmb ishld` before the G2 `ldar`; the writer has `dmb ish` after the even `stlxr` loop and before `stp host_rw,size`. NOT checked: the full files (no mingw/ARM64EC or iOS toolchain here). The scratch files are in scratchpad/hostcheck-er/e014-*.
- No env switch (reason in README "Off switch"). This is a judgement call against rule 3.

## Laptop compile: pending

## Second review: pending
