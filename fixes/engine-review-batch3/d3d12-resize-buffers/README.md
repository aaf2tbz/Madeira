# d3d12-resize-buffers: ResizeBuffers(0,0) uses the window size; ResizeBuffers fails while back buffers are held; GetFullscreenState returns the output (engine review E064 + E069)

One folder for both findings: their changes sit in the same lines of mad_swap_resize (madeira_d3d12.c:22415-22424, pristine 0.2.180), so the hunks cannot be kept apart.

## What
1. **E064.** If a game calls ResizeBuffers or ResizeBuffers1 with width or height 0, the size now comes from the window's client area, as DXGI defines it. Before this patch, 0 kept the old size. If the client area is also 0 (for example a minimised window), the old size is kept, as before.
2. **E069a.** While the game still holds a reference on a back buffer, ResizeBuffers now returns DXGI_ERROR_INVALID_CALL and leaves the old buffers and size as they were. Before, it logged the problem, dropped the buffers anyway and went on.
3. **E069b.** GetFullscreenState in full screen now gives back the swapchain's output, as Windows does. Before, it always returned NULL. The output comes from the existing GetContainingOutput, is asked for once and then kept. In windowed mode the answer is still NULL.

## Why (pristine 0.2.180, madeira-d3d12/src/pe/madeira_d3d12.c)
- :22421-22423 `if (count) s->desc.BufferCount = count;` `if (w) s->desc.Width = w;` `if (h) s->desc.Height = h;`. A 0 argument keeps the old value, and there is no GetClientRect fallback anywhere in mad_swap_resize (:22402-22434).
- Microsoft's documentation of ResizeBuffers says: "If you specify zero, DXGI will use the width of the client area of the target window". Wine's dxgi (dlls/dxgi/swapchain.c, d3d12_swapchain_resize_buffers) and DXMT's own Vulkan swapchain (dxmt/src/dxgi/dxgi_swapchain_vk.cpp:308-309 `/* Zero means the window's client size, as at creation. */ wsi::getWindowSize(...)`) do this too.
- Creation needs no change. DXMT's factory already fills in a 0 size from the window before it calls our CreateSwapChain (dxmt/src/dxgi/dxgi_factory.cpp:136-140 `// Make sure the back buffer size is not zero` ... `wsi::getWindowSize(hWnd, desc.Width ? nullptr : &desc.Width, ...)`). So the "do the same at creation" part of E064's fix idea is already covered.
- :22417-22420: when references are still outstanding, the code only logs `"ResizeBuffers: back buffer %u still has %ld outside references\n"` and then calls mad_swap_release_buffers. That function (:21784-21789) drops only the swapchain's own reference. The game's buffer survives and is never presented again. Wine's dxgi returns DXGI_ERROR_INVALID_CALL in this case (its log text is "Buffer %p has %lu references left").
- :22374-22379 swap_GetFullscreenState: `if (target) *target = NULL;`. The existing diagnostic mad_swd_getfs (:22363-22373) already says "output NULL although fullscreen (Windows returns the output)". Wine's dxgi asks GetContainingOutput once, keeps the result and AddRefs it for every caller.

## Games
- RE Village (E064, E069): inferred and unproven, and probably not the cause of the bug that was seen. The only Village ResizeBuffers line I could read passes an explicit size, `ResizeBuffers(count 3, 1408x648, ...)` (0.2.52 log 80c2496f, quoted in pending-prs/d3d12-resize-target/README.md), not 0,0. The fix follows the DXGI rules and helps any game that resizes with 0,0 after a WM_SIZE.
- E069: no log I read shows the "outside references" line. Black or frozen pictures after a resolution change are inferred, not proven.

## Risk
- E069a: a game that ignores the error no longer resizes, where it did before. This is the Windows behaviour, and the off switch restores the old one.
- E069a: the check counts every reference above the swapchain's own. The renderer takes references on textures in a few opt-in diagnostics: fi-field watch (:13680) and fi-nan-clean (:13738). If one of those holds a back buffer, the resize is refused. Turn the diagnostic off, or use the switch.
- E069b: in full screen, the first call creates one DXMT output object (EnumAdapters1/EnumOutputs), and every later call returns that same object. GetContainingOutput's swap-diag line is written only once.

## Off switch
Each part has its own switch. Only the exact value `0` turns a part off; `1` or unset keeps it on. Each switch is read once.
```
env.MADEIRA_D3D12_RESIZE_CLIENT = 0
env.MADEIRA_D3D12_RESIZE_REFS_FAIL = 0
env.MADEIRA_D3D12_FS_OUTPUT = 0
```
- MADEIRA_D3D12_RESIZE_CLIENT = 0: a 0 size keeps the old size (E064 off).
- MADEIRA_D3D12_RESIZE_REFS_FAIL = 0: log and continue, as before (E069a off).
- MADEIRA_D3D12_FS_OUTPUT = 0: always return a NULL output (E069b off).

ConfigCatalog note: these are 3 new env keys, all in madeira-d3d12. Default on, "0" = old behaviour. The build thread regenerates the catalog.

## Online
- https://learn.microsoft.com/en-us/windows/win32/api/dxgi/nf-dxgi-idxgiswapchain-resizebuffers: 0 means the client area, and every back-buffer reference must be released first.
- Wine (GitHub mirror) https://github.com/wine-mirror/wine/blob/master/dlls/dxgi/swapchain.c: d3d12_swapchain_resize_buffers (client rect for 0, INVALID_CALL while references are held) and d3d12_swapchain_GetFullscreenState (output kept from GetContainingOutput). I read it on 2026-11-28.

## Credit
The behaviour matches Wine's dlls/dxgi/swapchain.c (LGPL-2.1). No Wine code was copied: the code here is written fresh in this file's own style. Nothing comes from BCD. The patch edits around the madeira-bcd [swap-diag] lines but leaves them unchanged.

## Test (iPad log)
- `[madeira-d3d12] ml-erE064 ResizeBuffers(0x0): 0 = the window's client area, hwnd ... client WxH -> WxH` (first 16 times). After it, the `[swap-diag] ... now WxH` exit line should show the window's size.
- `... still has N outside references -- refused with DXGI_ERROR_INVALID_CALL, buffers kept (ml-erE069)` and `[swap-diag] #n ResizeBuffers -> DXGI_ERROR_INVALID_CALL (...)`. If the game then retries every frame, the line repeats every 100th time. If the game breaks there, try `env.MADEIRA_D3D12_RESIZE_REFS_FAIL = 0`.
- In full screen, `[swap-diag] GetFullscreenState ...` no longer ends with "output NULL although fullscreen". A single `[swap-diag] #n GetContainingOutput ...` line appears.

## Needs rebuild of
madeira-d3d12

## Files
d3d12-resize-buffers.patch: madeira-d3d12/src/pe/madeira_d3d12.c only. Apply with `patch -p1` from the Madeira root. It applies to pristine 0.2.180 and on top of batch 1 + batch 2 (scratchpad/all2), with a 107-line offset.
