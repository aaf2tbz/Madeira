# d3d12-dual-src-fallback (written Nov 29 for the build AFTER 181; NOT compiled, NOT reviewed)

**Problem (Subnautica 2, iPad, 0.2.181):** seafloor is flat blue with a grid of lighter squares (some squares partly filled). Unproven link to the log below.
**Log evidence** (logs/cam-181-2026-11-29/Subnautica 2/Subnautica2-Win64-Shipping.exe-2026-11-29_08-51-03.txt, claudepot on PC):
- line 70742 and 77974: `Fragment shader does not write to render target color(0), index(1) that is required for blending` (AGXMetalG16G_B0)
- line ~70741: `lazy pipeline failed at first draw (vs 'Main', ps 'MainPS'); its draws are skipped (failed 1)`; later summary `580 lazy pipelines built at first draw ... (2 FAILED, their draws skipped)`; `skips by site: L8777=258`, later `=833`.
- Same error is in the Nov 12 log (cameron-test11-nov12-runs.txt:71298). ml1023 already compiles the PS for dual-source when RT0 names SRC1 (log line 31714), so these 2 pipelines are a case that path does not cover. Cause of the mismatch is UNPROVEN; the likely reading is a PSO with SRC1 factors whose PS writes no o1 (D3D12 allows it, value 0).
- That these 2 pipelines draw the seafloor is UNPROVEN. The retest decides.

**Fix:** madeira-d3d12/src/pe/madeira_d3d12.c, mad_pso_realize. If the Metal build fails AND a blending colour attachment uses a Source1 factor, rewrite Source1 -> Zero, OneMinusSource1 -> One and build once more. Logs `dual-src-fallback: pipeline (vs, ps, blend '<D3D blend string>') ... -> OK|still failed`, so the retest can name the pipeline. Counter g_pso_src1_fixed.
**Off switch:** madeira.cfg `pso-dual-src-fallback = 0` (default 1). Not a per-game env line because it lives in the D3D12 layer, like pso-lazy.
**Not covered:** eager creation (pso-lazy = 0) and the tess/GS pipelines.
**Retest (plans/retest-queue.md):** Subnautica 2, same seafloor spot. Pass = log has "dual-src-fallback ... -> OK" AND seafloor textured. If OK but still squares, the link is wrong: remove the lead.
**Needs:** compile check on the laptop, second review, rebase against 181 source if madeira_d3d12.c moved.
