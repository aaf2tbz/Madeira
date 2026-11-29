# Halo MCC blank panel with X (Nov 29 2026, build 181, iPad Air M4)

Log: PC claudepot\logs\cam-181-2026-11-29\Halo\madeira-log-session-0921.txt (18.6 MB). No account values quoted below.

## Proven (log lines)
- MCC runs, 60 fps, fpMB=3154. The blank panel is Halo's embedded Chromium (libcef.dll loaded, thread "CrBrowserMain").
- Its renderer never starts, 3 times: `[child-end] unrealcefsubprocess.exe status=0xc0000142 lived=0.01-0.05s`
  (cmd line `UnrealCEFSubProcess.exe --type=renderer --disable-gpu-compositing --no-sandbox ...`).
- Reason chain: `[jit-pool] EXHAUSTED (image ...): want=0x1f8000 bump=0x3193c000/0x37b94000 tail_resv=0x620c000 freelist=2`
  -> `ntdll.dll: no JIT-pool copy for executable section .text` -> `[ec-child-ntdll] FAILED ... 0xc0000017`
  -> `[Wine child] BOOT FAILED at stage 'load_child_ec_ntdll'` (function ios_load_child_ec_ntdll, 0.2.181 source).
- `[pool-tail-for-head] none for want=0x1f8000 (image)`: pool-tail-for-head is ALREADY in 181 and found nothing: free_bytes=0x160000, largest=0x15c000 (< 0x1f8000). So it is not "free carves are stuck", the head is genuinely full of live copies.

## Where the pool went (image copies in the log: 274 copies, 452 MB)
mcc-win64-shipping.exe 1x 67 MB; steamclient64.dll 2x 49 MB; shell32 3x 29 MB; video64.dll 4x 26 MB; kernelbase 7x 21 MB;
eossdk 18 MB; libarm64ecfex 2x 13 MB; user32 4x 8.5 MB; ucrtbase 7x 8 MB; msvcrt 6x 6 MB; kernel32 7x 5 MB.
Head used ~830 MB of the 930 MB pool (the rest is anon RWX pages, not broken down here); tail 98 MB.
Many system DLLs are copied once per process (7 kernelbase, 7 kernel32). Run was under the Steam client (steamclient64, video64, SDL3.dll errors in log).

## Unproven ideas (none written; needs source + compile)
1. Reserve a small head headroom (e.g. 8 MB) that only child-process boot (ec ntdll 0x1f0000 + 0x110000 copy) may use. Smallest change, off switch env.MADEIRA_POOL_CHILD_RESERVE=0. Risk: needs a decision what the main process loses.
2. Share one read-only copy of per-child system DLL images between children of the same game (big change, risky).
3. Try the game without the Steam client children running (frees steamclient64 + video64 copies, ~75 MB) - a settings test, no code. Earlier run3 (Shipping exe directly, 0.2.101) closed by itself, so not proven to work.
Online: ProtonDB / Steam / CodeWeavers pages searched, nothing for this iOS pool failure; Wine MRs and forks NOT checked.

## Retest
Halo, same launch as Cameron's. Look for `[child-end] unrealcefsubprocess.exe` with status 0 and no `[jit-pool] EXHAUSTED`; panel should then draw.
