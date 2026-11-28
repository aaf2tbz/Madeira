# mip0-view-null (engine review E065, marker ml-erE065)

## What
mad_texture_view_id already spots a view whose first mip level is beyond the texture's level count. Its own comment says Metal's validation ends the process for such a view. Until now it logged `[mip0-view] ... Metal refuses it and ends the game` up to 8 times and then asked Metal for that view anyway. With this patch it returns 0 instead: no Metal view is made, and the descriptor gets texture id 0, which is the null form this file already writes for a null SRV (F:16475 `if (!r) { memset(e, 0, sizeof *e); return; }                                /* a null view */`). The log line now says `not made, the descriptor is null (ml-erE065)`.

Every caller handles 0: the UAV path stores it (F:14120, then mad_uavtex_put, which returns at once for id 0: F:13513 `if (!id) return;`), the SRV path stores it (F:16541). The ml1308 flat-view path keeps the array view when it gets 0 (F:6652 `if (v && v != r->gpu_resource_id) flat = v;`). The SRV min-LOD path asks again only with a level it has first clamped inside the texture (F:16569 `if (r->tex_mips && lvl0 + c >= r->tex_mips) c = ...`).

Not done: making madeira.cfg `mip0-full` default to 1 (the review's second idea). That needs a Horizon Forbidden West retest.

## Why (pristine 0.2.180, F = madeira-d3d12/src/pe/madeira_d3d12.c)
- F:13434 `static int mad_view_level_beyond(UINT lvl0, UINT tex_mips) { return tex_mips && lvl0 >= tex_mips; }`. F:13443 clamps only the length (nlvl), not lvl0.
- F:13445-13448: `... is refused by Metal's own validation (...) which ends the process: e.g. a UAV of level 1 of a texture made with MipLevels 0 (one level here unless mip0-full = 1). The call below is unchanged`.
- F:13452-13453 logs `Metal refuses it "` `"and ends the game%s`, then F:13471 `tex = MTLTexture_newTextureView(r->texture, pf, want, (uint16_t)lvl0, ...` runs regardless.
- F:12347 `g_mip0_full = mad_cfg_int_pe("mip0-full", 0)`; F:12326-12335: FSR 3.1 frame generation makes its pyramid with MipLevels 0 and GetDesc().MipLevels UAVs (Horizon Forbidden West's black squares).

## Games
Horizon Forbidden West with FSR 3.1 frame generation (the code comment's own case), and any game that makes per-mip UAVs of a MipLevels 0 texture while mip0-full = 0. Inferred: I read no crash log for it. With Metal validation off, what the old view did is undefined (inferred). With this patch the shader reads/writes a null descriptor instead, so FSR's extra pyramid levels stay empty (they had no storage before either).

## Off switch
```
env.MADEIRA_D3D12_MIP0_VIEW_NULL = 0
```
"0" asks Metal for the view, as before (and logs the old text). Unset or any other value returns the null descriptor. Read once, the first time such a view is seen. ConfigCatalog: new env key MADEIRA_D3D12_MIP0_VIEW_NULL (default on); the build thread needs to regenerate the catalog.

## Online
Nothing found beyond Apple's validation message already quoted in the code comment (F:13446-13447).

## Credit
None (own code).

## Test (iPad log)
- Look for `[mip0-view] r#... a view of level N of a texture with M level(s) ...: not made, the descriptor is null (ml-erE065)`.
- After it there should be no `texture view: ... levels N+...` line for that resource from mad_texture_view_id, and no Metal validation abort about `mipmapLevelCount`.
- With `env.MADEIRA_D3D12_MIP0_VIEW_NULL = 0` the old text `Metal refuses it and ends the game` comes back.

## Needs rebuild of
madeira-d3d12 (PE DLL only)
