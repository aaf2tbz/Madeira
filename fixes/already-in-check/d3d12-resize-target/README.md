# d3d12-resize-target: ResizeTarget resizes a windowed swapchain's window (RE Village picture in a quarter of the screen)

Thread: "Fix Wine 11.22 stuck at startup". Written Nov 20, 2026. Not built, not device-tested. Stacks on d3d12-swap-factory.

## Symptom (0.2.52, iPhone, log 80c2496f, plus Cameron's screenshot)
The picture covers only part of the screen, with a Windows title bar showing. Log:

    [win-create] hwnd=0x1005e style=04ca0000 ex=00000100 requested={0,0,1926,1112} (1926x1112) actual={0,0,1920,1080} (1920x1080) cut to the maximum window size tid=00f0
    [display-shape] resolution=1408x648 mode=fit
    [desktop-fit] hwnd=0x1005e client-px={3,29 1914x1048} desk=1408x648 -> view=(35.1,376.8 369.8x202.5)
    [swap-diag] #1 ResizeTarget(1408x648, refresh 60/1, ...) ... -> S_OK at once: a no-op, the window and the display mode keep their size
    [swap-diag] #1 ResizeBuffers(count 3, 1408x648, ...) ... now 1408x648 x3 format 28

## Cause
Proven by the lines above: the game opens a captioned 1920x1080 window on a 1408x648 desktop, then calls ResizeTarget(1408x648),
which madeira-d3d12 ignores (swap_ResizeTarget only logs). So the window stays 1920x1080 and the desktop fit shrinks it to a
370x202 pt view. Reasoning, not log: on Windows, ResizeTarget on a windowed swapchain resizes the window so its client area
matches the mode, keeping its style and position (Wine's wined3d does it with AdjustWindowRectEx and a synchronous MoveWindow that keeps the position; this patch posts the move asynchronously instead, on purpose, see Fix).
The exact view size from [desktop-fit] is not re-derived here.

## Fix
swap_ResizeTarget, windowed swapchain only, non-zero size: client rect -> AdjustWindowRectEx with the window's own style and
exstyle -> SetWindowPos(SWP_NOMOVE | SWP_NOZORDER | SWP_NOOWNERZORDER | SWP_NOACTIVATE | SWP_ASYNCWINDOWPOS). The move is posted
to the window's thread, as the existing fullscreen-window code does, because ResizeTarget runs on another thread (tid 011c vs
the window's 00f0). user32 is looked up at the call, so the DLL's imports don't change. Full screen stays a no-op (the display
mode is still not changed). Log: `[madeira-d3d12] resize-target: window <hwnd> client -> WxH (window WxH)`.

What to expect: with style 04ca0000 (borders 3/29/3/3 from [desktop-fit]), a 1408x648 client gives a window of about
1414x680. That is still taller than the 648 desktop, so the picture should get much bigger than 370x202 pt but keep the title
bar and not fit exactly. The 1920x1080 in-app Resolution setting is still the clean workaround. The next log shows the new
[desktop-fit] line. The resize-target line is capped at 16, and the [swap-diag] ResizeTarget line now says "resize was posted"
when it acted.

## Off switch
env.MADEIRA_D3D12_RESIZE_TARGET = 0 brings back the no-op.

## Workaround with no build
Set Village's Resolution in Madeira to 1920x1080 so the desktop matches the game's 1920x1080 window.

## Files
d3d12-resize-target.patch, against madeira-d3d12/src/pe/madeira_d3d12.c *with d3d12-swap-factory applied* (0.2.45 base). Apply
with `git apply -3`. Not compiled here.
