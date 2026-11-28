# scissor-mip-clamp (engine review E057, marker ml-erE057)

## What
Metal refuses a scissor that reaches outside the render pass. Madeira clamps the scissor before each draw, but it clamps to the full (mip 0) size of render target 0, or of the depth target. The render pass itself is the size of the mip level that is bound. So a draw into mip 1 or lower could get a scissor larger than the pass. A pass with no attachments was not clamped at all. Now the clamp uses the pass's own size, which Madeira already keeps (enc_w / enc_h). For a pass with no attachments, that size is the viewport area.

## Why (pristine 0.2.180, madeira-d3d12/src/pe/madeira_d3d12.c)
- 8732 `UINT tw = e->enc_nrt && e->enc_rt[0] ? e->enc_rt[0]->width : (e->enc_depth ? e->enc_depth->width : 0);` (8733 is the same for the height), and 8736 `if (tw && x1 > (LONG)tw) x1 = (LONG)tw;`. For a pass with no attachments, tw = 0, so no clamp is done.
- The pass size is per level: 4657 `if (!w) { w = r->width >> e->rtp[i].level; h = r->height >> e->rtp[i].level; }` (4675 does the same for depth). 4705 `rpi.render_target_width = w; rpi.render_target_height = h;`. 4747 `e->enc_w = w; e->enc_h = h;`.
- Pass with no attachments: 4623 `exec_attachless_area(e, &w, &h)`, which at 4230 is the viewport's `TopLeftX + Width`.
- A pass carried over from an earlier list restores enc_w / enc_h too (4037), so the value is set whenever a render encoder is open.

## Games
Cyberpunk 2077, Subnautica 2, RE Engine games (RE4, RE Village): **inferred, unproven.** Any engine that draws into mip chains (bloom or downsample chains, Hi-Z) with a full-size scissor can hit this. No log line names the scissor clamp, so no log proves it. With Metal validation off, an out-of-range scissor is undefined. It could explain garbage or black post-processing, but that is unproven.

## Off switch
```
env.MADEIRA_D3D12_SCISSOR_PASS_CLAMP = 0
```
"0" clamps to mip 0 of target 0 again, as before (and passes with no attachments are not clamped). Unset, "1" or any other value gives the new behaviour. The value is read once and cached, and the first draw with a scissor logs which mode is on.

ConfigCatalog: new env key MADEIRA_D3D12_SCISSOR_PASS_CLAMP (default on). The build thread needs to regenerate the catalog.

## Online
https://github.com/gamesir-labs/dxmt/commit/204fd91 ("fix(d3d12): track attachments and clamp scissors"). I read it through a web fetch summary: it clamps the scissor to the render encoder's `render_target_width`, which is the pass's size, the same rule as this patch. https://github.com/3Shain/dxmt/commit/f9137b6 (d3d11 scissor clamp to the RT size) was listed by the review's online check. I did not read that one. No code was taken from either.

## Credit
None: own code. The idea matches gamesir-labs/dxmt 204fd91, but no code was copied.

## Test (iPad log)
- One line `[madeira-d3d12] ml-erE057 scissor clamp = render pass size (bound mip level)` at the first draw with a scissor.
- Look at bloom, depth of field and other post-processing in Cyberpunk, Subnautica 2 and RE titles. With Metal API validation on (if used), there should be no "scissor rect ... must be <= render pass width/height" aborts.

## Needs rebuild of
madeira-d3d12
