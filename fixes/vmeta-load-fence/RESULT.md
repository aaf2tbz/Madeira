# RESULT: vmeta-load-fence (laptop, 2026-11-29T22:17Z; second review, independent)

## Apply: FAIL as written, PASS rebased (vmeta-load-fence-181.patch)
- The original does not apply at fuzz 0 to 0.2.181 or to the PC's 0.2.180:
  - Core.cpp hunk 1 needs fuzz 2.
  - Both Module.cpp hunks fail. In 181 the context has smc-block between jit-inval and section-views.
- Rebased onto 0.2.181 as fixes/vmeta-load-fence/vmeta-load-fence-181.patch (from FEX/, -p1). The added and removed lines are identical to the original; only the anchors moved.

## Compile: PASS
Full ARM64EC FEX build (llvm-mingw, -DFEX_IOS_HOST=1, FEX_IOS_HOST_BUILD=ON) with the rebased patch: libarm64ecfex.dll links, and none of the warnings are in the new lines. WOW64 build not run (the same Core.cpp and OpcodeDispatcher.h; the switch stays 0 there).

## Review: PASS WITH NOTES
1. The reset is placed correctly, once per block, right after BlockInForceTSOValidRange. The first forced load in every metadata block is fenced, which is conservative. Non-metadata blocks never get a fence. Nothing leaks across blocks.
2. Off costs nothing in generated code: the check runs at JIT compile time.
   - Marked: both _LoadMemAutoTSO overloads and the ldp path.
   - Not marked (this only weakens the fix): direct _LoadMem at OpcodeDispatcher.cpp:3455 (string op) and :4793 (x87), vector element/broadcast/masked/gather loads, A.NonTSO loads, and atomics.
3. The barrier is right. ldapr/ldar only order later accesses, so a fence is needed in front. FenceType::Load emits `dmb ld` (full system), slightly stronger than ishld.
4. No ODR or link issue: one extern "C" definition in Core.cpp, the same pattern as FEX_MadeiraSmcBlock.
5. Unproven: the CS2 crash load (mov rsi,[rbx+8], node->next) depends on the address from the head load, and ARM already keeps that order. Whether this reaches the crash only the retest can show.

Off: env.MADEIRA_EC_VMETA_LOAD_FENCE unset/0 (default). Retest: CS2 with =1.
