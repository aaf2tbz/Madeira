# rtv-format-view (engine review E062, marker ml-erE062)

## What
A render-target view (RTV) names a pixel format. madeira-d3d12 ignored it and always drew into the texture's own Metal format. The pipeline, though, takes its colour format from the PSO's RTVFormats. An sRGB RTV of a UNORM or TYPELESS texture therefore drew through an sRGB pipeline into a UNORM attachment. Flip-model swapchains force exactly that pattern: the back buffers cannot be sRGB, so engines make an `..._UNORM_SRGB` RTV of them.

This patch stores the RTV's Metal format in the RTV descriptor when it differs from the texture's and has the same size (`mad_pf_bytes`). When a render pass, or the pass that flushes a pending clear, attaches that RTV, it attaches a cached format view of the whole texture (made with the existing `mad_texture_view_id`) instead of the texture itself. Levels, slices and planes stay in the view, so the existing level/slice/plane addressing (`mad_attach_view`) is unchanged. Two RTVs of the same subresource in different formats now count as different attachments (`mad_rtvp_eq`), so the open pass is not reused across them, and a pending clear made through one view is flushed before a pass that binds the other.

No size change: `pf` is packed into the 16 bits `level` had (`UINT16 level : 6, pf : 10;`). Level needs at most 4 bits (D3D12 allows at most 15 mips), and pf needs 10 bits (the highest Metal format in winemetal.h is 555, BGR10_XR_sRGB). So `struct mad_rtvp` stays 8 bytes and `struct mad_rtv` stays 16. The RTV/DSV descriptor stride (F:1466-1469, `sizeof(struct mad_rtv)`) therefore stays 16 with the switch on or off, and heaps (F:16376) and OMSetRenderTargets stepping (F:19868) are unchanged. Making the stride depend on the switch was not needed. It would also not have been safe as a run-time stride with a fixed struct: a 24-byte struct in 16-byte slots overlaps the next descriptor. A MipSlice above 63 (invalid in D3D12) would now wrap at 64 instead of 65536.

Not done, on purpose: the DSV desc's Format and its READ_ONLY_DEPTH/STENCIL flags (the review mentions them too). They are still ignored as before. ClearRenderTargetView *with rectangles* (madeira-bcd clear-rects) still draws into the texture itself, because its clear pipeline is built for the resource's format (F:6112 `pso = mad_clear_pso(d, r, is_depth);`, F:6137 attaches `r->texture`).

## Why (pristine 0.2.180, F = madeira-d3d12/src/pe/madeira_d3d12.c)
- F:1416 `struct mad_rtvp { UINT16 level, slice, layers, plane; };` has no format.
- F:16435-16457 device_CreateRenderTargetView reads ViewDimension, MipSlice and the slice fields, never `desc->Format`.
- F:4647 `rpi.colors[i].texture = r->texture;` (main pass) and F:4171 `rpi.colors[0].texture = e->pend[i].res->texture;` (pending-clear pass). mad_attach_view (F:3600-3604) sets only level, slice and depth_plane.
- F:19470-19474: the pipeline maps `desc->RTVFormats[i]` and sets `rp.colors[i].pixel_format = pf;`.
- F:14896 / F:14902: `R8G8B8A8_UNORM_SRGB` -> `WMTPixelFormatRGBA8Unorm_sRGB`, `B8G8R8A8_UNORM_SRGB` -> `WMTPixelFormatBGRA8Unorm_sRGB`, while `_UNORM`/`_TYPELESS` map to the plain formats (F:14895, F:14900-14901).
- Every texture has PixelFormatView usage: F:15103-15104 `/* Views may reinterpret typeless and sRGB/linear pairs. */ ti->usage = ... | WMTTextureUsagePixelFormatView`. Swapchain buffers are ordinary resources made through mad_create_resource (F:21863), whose texture path uses that same builder (F:15137), so they get it too.
- Pass reuse compares sub-views with mad_rtvp_eq (F:4252-4253, exec_same_targets), hence pf is part of it.

## Games
R.E.P.O., Deep Rock Galactic, Grounded (madeira-d3d12 route, dark / washed-out or black image reports): inferred, unproven. No log I read shows the RTV formats these games use. Elden Ring uses the vkd3d route and is not affected. The new log line (below) will show whether a game takes this path.

## Off switch
```
env.MADEIRA_D3D12_RTV_FORMAT = 0
```
"0" ignores the RTV's format, as before. Unset or any other value uses it. Read once, on the first CreateRenderTargetView with a format. ConfigCatalog: new env key MADEIRA_D3D12_RTV_FORMAT (default on); the build thread needs to regenerate the catalog.

## Online
- Microsoft, DXGI_SWAP_CHAIN_DESC1: flip-model buffers cannot be sRGB, use an sRGB RTV instead: https://learn.microsoft.com/en-us/windows/win32/api/dxgi1_2/ns-dxgi1_2-dxgi_swap_chain_desc1
- vkd3d-proton creates its RTV image view in the descriptor's format: libs/vkd3d/resource.c, d3d12_rtv_desc_create_rtv (line 8857; `init_default_texture_view_desc(&key.u.texture, resource, desc ? desc->Format : 0)` at line 8873), https://github.com/HansKristian-Work/vkd3d-proton/blob/master/libs/vkd3d/resource.c (read only, no code taken).
- No Metal-translator issue for this exact case was found.

## Credit
None (own code).

## Test (iPad log)
- New line, up to 8 times: `[madeira-d3d12] ml-erE062 RTV of Backbuffer 1920x1080: format 29, drawn through a pf71 view of the pf70 texture`. Format 29 is R8G8B8A8_UNORM_SRGB.
- Then `[madeira-d3d12] texture view: type 3 -> 3, fmt 70 -> 71, ...` from mad_texture_view_id for that view.
- On screen: the image's brightness/gamma should change on affected games (no longer the too-dark linear result). With Metal validation on, there should be no "pixel format ... does not match" abort for colour attachments.
- With `env.MADEIRA_D3D12_RTV_FORMAT = 0`, neither line appears, and the image should match the old build.

## Needs rebuild of
madeira-d3d12 (PE DLL only)
