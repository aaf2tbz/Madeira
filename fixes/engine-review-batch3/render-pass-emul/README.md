# render-pass-emul (engine review E063, marker ml-erE063)

## What
The command list answers QueryInterface for ID3D12GraphicsCommandList4, and CheckFeatureSupport OPTIONS5 is zeroed, which reports RenderPassesTier 0. Tier 0 means "the runtime emulates render passes"; it does not tell the game to avoid them. But BeginRenderPass and EndRenderPass were the generated stubs: they only log `unimplemented`. A game that uses the render-pass API bound no render targets and got no clears or resolves.

This patch emulates them with calls the list already has:
- BeginRenderPass = OMSetRenderTargets with the descriptors whose beginning access binds them (DISCARD, PRESERVE, CLEAR, PRESERVE_LOCAL_RENDER; not NO_ACCESS or PRESERVE_LOCAL_UAV; PRESERVE_LOCAL_SRV only for a depth/stencil plane with BIND_READ_ONLY_DEPTH/STENCIL), packed in order as vkd3d-proton does. Then ClearRenderTargetView / ClearDepthStencilView for every CLEAR access, except on a RESUMING pass.
- EndRenderPass = ResolveSubresource for every colour target whose ending access is RESOLVE, except when the pass was begun with SUSPENDING (the resolve then happens when the resumed pass ends). The resolve parameters are copied at BeginRenderPass (at most 16 per pass), so the game's arrays need not outlive the call.
- DISCARD (beginning or ending) is treated as PRESERVE, which D3D12 allows.

Not done, each named once in the log: depth/stencil resolves (exec_resolve skips depth textures anyway, F:9894), resolve modes other than AVERAGE, and resolves into part of the destination (DstX/DstY or SrcRect origin not 0). A resolve whose SrcRect is smaller than the subresource but starts at 0,0 is done for the whole subresource. ALLOW_UAV_WRITES needs nothing here.

## Why (pristine 0.2.180)
- madeira-d3d12/src/pe/madeira_d3d12_stubs.h:750-755: `stub_ID3D12GraphicsCommandList7_BeginRenderPass(...) { madeira_d3d12_note_unimplemented("ID3D12GraphicsCommandList7", "BeginRenderPass"); }` and the same for EndRenderPass; assigned at stubs.h:859-860.
- madeira-d3d12/src/pe/madeira_d3d12.c (F):2007: list_QI answers `IID_ID3D12GraphicsCommandList4`. F:11866: OPTIONS5 is `memset(o, 0, sizeof *o);` (RenderPassesTier 0; only RaytracingTier is set afterwards, F:11873).
- F:21461-21512: the vtable overrides (madeira_fill_ID3D12GraphicsCommandList7 first, then list_* methods) do not set BeginRenderPass/EndRenderPass.
- The calls used already exist: list_OMSetRenderTargets (F:19859), list_ClearRenderTargetView (F:19875), list_ClearDepthStencilView (F:19895), list_ResolveSubresource (F:20600). ResolveSubresourceRegion is not overridden, so the whole-subresource ResolveSubresource is used.

## Games
R.E.P.O., Deep Rock Galactic, Grounded (black screens on the madeira-d3d12 route): inferred, unproven. I found no `unimplemented: ID3D12GraphicsCommandList7::BeginRenderPass` line in the logs I could read (scratchpad logs-local), so it is not tied to a game yet. The new log line shows whether a game uses render passes.

## Off switch
```
env.MADEIRA_D3D12_RENDER_PASS = 0
```
"0" keeps the stubs (the old `unimplemented` log). Unset or any other value emulates render passes. Read once, on the first BeginRenderPass/EndRenderPass. ConfigCatalog: new env key MADEIRA_D3D12_RENDER_PASS (default on); the build thread needs to regenerate the catalog.

## Online
- D3D12 render-pass spec: at tier 0 "render passes are implemented by the runtime / software emulated": https://microsoft.github.io/DirectX-Specs/d3d/RenderPasses.html and https://learn.microsoft.com/windows/win32/api/d3d12/ne-d3d12-d3d12_render_pass_tier
- vkd3d-proton (LGPL-2.1) read for the semantics, no code copied: libs/vkd3d/command.c (https://github.com/HansKristian-Work/vkd3d-proton/blob/master/libs/vkd3d/command.c), d3d12_command_list_BeginRenderPass at line 20914 (clears/loads only when not RESUMING, line 20934 ff.; only views whose access binds are packed into the attachment list), d3d12_render_pass_beginning_access_binds_to_rasterizer at line 20830 (which access types bind), EndRenderPass at line 21203 (`terminating = !(list->render_pass_flags & D3D12_RENDER_PASS_FLAG_SUSPENDING_PASS)`, line 21230). The type definitions match Wine's include/d3d12.idl lines 4607-4691 in this tree.

## Credit
None (own code). Semantics checked against vkd3d-proton as above.

## Test (iPad log)
- New line, up to 4 times: `[madeira-d3d12] ml-erE063 BeginRenderPass emulated: N targets (M bound), depth bound|none, flags 0x.., K colour resolves`.
- The old `unimplemented: ID3D12GraphicsCommandList7::BeginRenderPass` / `EndRenderPass` lines should be gone.
- Possible new lines: `ml-erE063 render pass: resolve mode %u is not done`, `... a resolve is not done (...)`, `... a depth / stencil resolve is not done`.
- After it, the usual `ResolveSubresource: ...` line (F:20608, first 4 only) for passes that resolve.
- With `env.MADEIRA_D3D12_RENDER_PASS = 0` the `unimplemented` lines come back.

## Needs rebuild of
madeira-d3d12 (PE DLL only)
