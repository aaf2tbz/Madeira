# dxmt-enqueue-setevent (WRITTEN Nov 28 by fork deep scan; not compiled)

What: DXMT's IDXGIDevice2::EnqueueSetEvent always returns E_FAIL (src/d3d11/d3d11_device.cpp:1479 in 0.2.180).
The patch makes it signal the event once queued GPU work is done, via the immediate context's existing
Flush1(D3D11_CONTEXT_TYPE_ALL, hEvent) path (MTLSharedEvent_setWin32EventAtValue, already in our tree).

Credit: xiaoyi1212, gamesir-labs/dxmt commit 0405de704364686ad21a91574e4826f7e66615b5
("test(d3d11): cover DXGI event scheduling"), branches dev-main/test-dev, also on SwonDev/upstream-dxmt.
License: LGPL-2.1-or-later (DXMT for GameHub, derived from DXMT). Not BCD. Not AGPL.

Off switch: env.MADEIRA_DXMT_ENQUEUE_SETEVENT = 0 (back to E_FAIL). Default ON.

Why (UNPROVEN for us): Garry's Mod logs show the CEF menu's GPU process dying:
  logs/game-runs-2026-11-25-0299/_device-logs/gmod.exe-2026-11-23_22-49-11.txt:15813
  "[WARNING:gpu_process_host.cc(1262)] The GPU process has crashed 1 time(s)" (then 2, 3)
  (also logs/gmod-0.2.101/gmod-cef-extract-trimmed.txt).
A second fork (Blahkaey/wine-salkim d957be454eb7, Wine's own dxgi) says E_NOTIMPL here
"makes Chromium's GPU process treat the device as unusable and tear itself down". Nothing in our logs
shows EnqueueSetEvent being called (DXMT does not log it). This is a second suspect next to
pending-prs/gmod-sandbox-reparse (sandbox rule error = 2); the two touch different code and do not clash.
Same path also used by other CEF/Chromium processes (Ubisoft Connect libcef, BeamNG UI, Steam webhelper) - unproven.

Test: GMod with this build, no other change; success = no "GPU process has crashed" lines and the menu loads.
Then with env.MADEIRA_DXMT_ENQUEUE_SETEVENT = 0 to confirm the change is what helped.
Apply: cd Madeira/dxmt && git apply -p1 dxmt-enqueue-setevent-1.patch (git apply --check passed on 0.2.180 tree).
