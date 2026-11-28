# barrier-in-pass-log (engine review E058, marker ml-erE058). DIAGNOSTIC ONLY

## What
When a game puts a ResourceBarrier between two draws, Madeira leaves the open render pass open by default. Inside one Metal render encoder, the draws are not ordered against each other's UAV writes. So that barrier orders nothing. **This patch does not fix that.** A correct fix needs a design for splitting the render pass: which barriers split it, the store-and-reload cost on a tile GPU, and how this fits with fence-chain mode 6, which already handles the pass separately. That design is not written here, as the brief allows for E058.

What the patch does: when a barrier that is not read-to-read leaves a render pass open after it already has draws, and the next draw then lands in that same pass, the log names it. The line gives the barrier's class, whether the barrier names one of the pass's own attachments, the encoder number (R#n, the same number as the ml1142 encoder labels), and the number of draws before the barrier. That shows whether a game actually hits the case before anyone designs the split.

## Why (pristine 0.2.180, madeira-d3d12/src/pe/madeira_d3d12.c)
- 10402 `ml1098: madeira.cfg barrier-render = 1 closes the render pass too (Astra's conservative experiment)`. 10403 `mad_cfg_int_pe("barrier-render", 0)`.
- 10426 `if (e.cenc || e.benc || (g_barrier_render && e.renc)) { ... exec_end(&e); }`: by default only compute and blit encoders are closed.
- Mode 6 (10406-10419) keeps a pass open when `e.f6_enc_synced` (10413 `if (e.renc && (!e.f6_enc_synced || g_barrier_render))`).
- 8636-8645 (ml1311): draws in one pass that read back and rewrite a UAV lost "whole SIMD-group blocks of a layer". The attachless-split work-around is opt-in (8645 `mad_cfg_int_pe("attachless-split", 0)`).
- Barrier classes are recorded at 20394-20418 (BC_RAR, BC_RAW_ATT, BC_RAW_COPY, BC_RAW_UAV, BC_ALL; enum at 497).
- Subnautica 2 log /mnt/project-files/games/subnautica-2/logs/cameron-wave13-nov7-swap-donor.txt line 16752: `[madeira-d3d12] ml1098 barrier-render = 0 (render passes left open at ResourceBarrier)`. That shows the default is in effect. No line shows a UAV barrier inside an open pass, which is what this patch adds.

## Games
Subnautica 2 and Cyberpunk 2077 (UE5 pixel-shader UAV writers; Cyberpunk RT and denoise draws): **inferred, unproven.** This patch exists to prove or rule them out.

## Off switch
```
env.MADEIRA_D3D12_BARRIER_IN_PASS_LOG = 0
```
"0" gives no new lines, as before. Unset, "1" or any other value logs. The value is read once and cached. The log is throttled: the first 32 lines, then every 1000th, each with a running count. Nothing else changes: passes are closed exactly as before. To try the existing split, `madeira.cfg barrier-render = 1` is unchanged.

ConfigCatalog: new env key MADEIRA_D3D12_BARRIER_IN_PASS_LOG (default on). The build thread needs to regenerate the catalog.

## Online
- https://github.com/KhronosGroup/MoltenVK/commit/086c680 ("Fix pipeline barriers not working inside self-dependent subpasses on Apple GPUs"). I read it through a web fetch summary. On Apple silicon, an image barrier inside an active Metal render pass ends the pass (encodeStoreActions) and begins a new one. In other words, the fix needs a pass split, not an in-encoder barrier.
- https://github.com/KhronosGroup/MoltenVK/commit/d22d9e3 and 9c66f04 were listed by the review's online check. I did not read them.
- No code was taken.

## Credit
None (own code).

## Test (iPad log)
- `[madeira-d3d12] ml-erE058 ResourceBarrier (<class>[, names an attachment of this pass]) between draws of one render pass R#<n> (<d> draws before it): the pass stayed open, so it orders nothing there (<count> so far; ...)`.
- The class "after UAV writes" or "full" in a UE5 title, at the same R# as visible holes or blocks, would back E058. Then try `barrier-render = 1` on that run as the comparison.
- No such line during a whole session means the case does not happen there.

## Needs rebuild of
madeira-d3d12
