# d3d12-dual-source-mrt: no dual-source blending on multi-render-target pipelines (Metal validation abort)

Thread "Fix Cyberpunk crash at start", Nov 28 2026. Base: source/madeira-0.2.180, madeira-d3d12/src/pe/madeira_d3d12.c. Native (PE DLL) change: needs a build; NOT compiled, NOT device-tested.

## Credit / license
Ported from arabdogwater/Madeira (GPL-3.0, not BCD): commits b03d0108a "Keep dual-source blend factors off render targets after the first" then 1b1f18f27 "Drop dual-source blending from multiple-render-target pipelines" (patches in plans/fork-deep-scan-data-2026-11-28/arabdogwater-cyberpunk/). Both apply to 0.2.180 with only line offsets. Mark in the build's credits.

## Why (our own log, iPad16,8, 0.2.180, run 6a1)
Cyberpunk got PAST the menu and died while loading the game at 221 s: `validateWithDevice:5101: failed assertion 'Render Pipeline Descriptor Validation / MTLRenderPipelineDescriptor color render target(2) is using a blend factor (MTLBlendFactorSource1Color) which is can only be used for render target 0 / Dual source blending is used in combination with multiple render targets'`, then `[exc-disp] raise ... code=80000101`, `[child-end] cyberpunk2077.exe status=0xa lived=221.03s`. Not memory: 0 iOS memory warnings, 0 jit-pool EXHAUSTED, 0 newBuffer failed. The fork hit the identical assert on iPhone (Cyberpunk 2.5, "while a save loads") and fixed it in these two commits.

## Change
- RT1 and up use the first-source blend factors in place of Source1 ones.
- A pipeline with dual-source blending AND more than one colour target is compiled and blended as an ordinary multi-target one (pixel stage not converted for dual-source, every Source1 factor becomes its first-source equivalent). Single-target dual-source pipelines unchanged.
- NEW (mine): off switch `d3d12-dual-source-fix` (madeira.cfg / game config, default 1; 0 restores the old behaviour = Metal's validation abort). Key added to the catalog.

## Not checked
- Compile (ARM64EC PE build); visual effect of the substituted blend factors in the game (D3D12 leaves the combination undefined; the fork reports 18-30 fps in play with it).
- The Swift catalog test / host tests were not run for the catalog line.
