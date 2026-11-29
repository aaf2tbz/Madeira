# d3d12-swap-factory: give DXMT v0.80's dxgi.dll the swapchain interface it now asks for (RE Village crash, 0.2.47)

Thread: "Fix Wine 11.22 stuck at startup". Written Nov 20, 2026. Not built, not device-tested.

## Symptom (0.2.47, iPhone, log 9149a9e8)
Village makes its D3D12 device, queues, heaps and textures. Then these lines appear in a row (log lines 16548-16550; the first three carry no thread id):

    [madeira-d3d12] CommandQueue QueryInterface refused: {6c030003-460a-4b19-909b-38f97d203e45}
    [madeira-d3d12] CommandQueue QueryInterface refused: {e7d6c3ca-23a0-4e08-9f2f-ea5231df6633}
    err:   Unsupported device type
    D 16C Exception: Code: C0000005 Address: 13303B27E AV READ of B8

(The crash is at re8+0x4BEB27E, `x86=8b 83 b8 00 00 00` = mov eax,[rbx+0xb8], from `[guest-exact]` and `[guest-ctx]` on thread 016c. RBX=0 is from the `[x86_live]` dump; one `[guest-state]` line shows another rbx value, so which register held NULL is not fully settled.)

## Cause
Proven: the refused IIDs are the two that DXMT's dxgi asks for, and our queue answers neither. Inferred (marked below): that this is what crashes the game.
- `err:   Unsupported device type` is DXMT's dxgi.dll, dxmt/src/dxgi/dxgi_factory.cpp:132, in CreateSwapChainForHwnd. It asks the
  device it is given (the command queue) for `IMTLSwapChainFactory` {6c030003-...} (dxgi_interfaces.h:24), then for vkd3d's
  `IDXGIVkSwapChainFactory` {e7d6c3ca-...} (dxgi_vk_interfaces.h:102). If neither answers, it returns DXGI_ERROR_UNSUPPORTED.
  These are exactly the two refused IIDs above. Source (0.2.45 zip, dxmt/src/dxgi/dxgi_factory.cpp:127-133):

      if (FAILED(pDevice->QueryInterface(IID_PPV_ARGS(&swapchain_factory))) &&
          (!VkSwapChainEnabled() ||
           FAILED(pDevice->QueryInterface(IID_PPV_ARGS(&vk_swapchain_factory))))) {
        ERR("Unsupported device type");
        return DXGI_ERROR_UNSUPPORTED;
- madeira_d3d12.c only answers the older `IMTLDXGIDevice` {6bfa1657-...} (queue_QI, ml857 swapchain bridge). DXMT's dxgi no
  longer asks for that anywhere (grep of dxmt/src: the only IMTLDXGIDevice mention left in a .cpp is a comment).
- So no swapchain is created. The game then reads through a NULL pointer. That the NULL is the missing swapchain is
  inferred: it is on the same thread right after the failure, with nothing in between. Unproven, but it is the only failure there.
- Every D3D12 game on madeira-d3d12 with DXMT v0.80 (0.2.34 and later) should hit this. That is inferred, not checked
  against other logs.

## Fix
The command queue also answers `IMTLSwapChainFactory`, with a small tear-off (IUnknown + CreateSwapChain). It has the same
CreateSwapChain signature as IMTLDXGIDevice::CreateSwapChain, so it goes to the existing bridge, `mad_swapchain_create`. Tear-off
QI for anything else goes to the queue, as the IMTLDXGIDevice tear-off already does. Logs:
`[madeira-d3d12] swap-factory: dxgi asked the queue for IMTLSwapChainFactory; swapchain bridge engaged` and
`[madeira-d3d12] swap-factory: CreateSwapChain WxH fmt F buffers N -> hr 0x...`.

The new IID is checked before the normal QI, so a working run no longer prints `CommandQueue QueryInterface refused: {6c030003-...}`.

## Off switch
env.MADEIRA_D3D12_SWAP_FACTORY = 0 refuses the query again (the 0.2.47 behaviour). Only the exact value `0` turns it off,
like the other MADEIRA_* switches in this file.

## What to look for in the next run
The two swap-factory lines with `hr 0`, no "Unsupported device type", and then the bridge's existing Present lines.

## Files
d3d12-swap-factory.patch against the 0.2.45 source (madeira-d3d12/src/pe/madeira_d3d12.c; this part is unchanged in
0.2.47 unless the build thread says otherwise). Apply with `git apply -3` from the Madeira root. Not compiled here: it needs the
PE toolchain's d3d12/dxgi headers.
