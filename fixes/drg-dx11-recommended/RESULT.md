# RESULT: drg-dx11-recommended (laptop, 2026-11-30T00:14Z; second review, independent)

**Verdict: PASS WITH NOTES**

Applied on 0.2.181 (the laptop's 181 tree) in the 22:50Z batch order, together with the other batch patches. Swift whole-app typecheck of all of them together: 0 new errors (only the old Squeeze one). ConfigCatalog.generated.swift hunks left out (this tree's catalog is not the regenerated one; regenerate on the PC).

1. All keys are real: env.MADEIRA_EC_HOOK_TRACE (catalog), pool-split (StikJITHelper.swift:598), env.MADEIRA_X64_IMAGE_NOCOPY (virtual_ios.c:20085). programArguments exists.
2. A player who already has DRG with an untouched list gets the config lines only, not `-dx11`, until they tap Reset to Recommended.
3. A player with their own config gets RecommendedMerge: NOCOPY=1 and pool-split=1 can be added without `-dx11`, on the D3D12 path, where they were never tested. Their own lines are kept.
4. Version 1, no off switch (as the README says).
Decide whether existing DRG players should be told to tap Reset to Recommended.
