# kcb-table (Overwatch 2, Nov 29 2026, OW2 Opus thread)

rev `kcb-table-1` (patch `kcb-table-1.patch`). Wine unix side only: `build/ntdll-unix/loader_ios.c`, `build/ntdll-unix/signal_arm64_ios.c`.
Base: 0.2.180 source (the 181 snapshot has no ntdll-unix; laptop: apply on the current branch). `git apply --check -p1` passes on 0.2.180.
Not compiled here. Not device-tested. Our own code (no fork, no BCD, no AGPL).

**Off switch:** `env.MADEIRA_KCB_TABLE_FIX = 0` (both parts). Log: `[kcb-table] rev=kcb-table-1 on`.

## Online
Searched Wine/winehq lists for a 64-bit process running wow64win callbacks / BTCpuGetContext crash: nothing relevant. Upstream Wine can't hit this: real processes never share a PEB. It comes from our pseudo-process PEB clone.

## Cause (log lines, 0.2.181 fresh + fresh2 runs, Nov 29)
1. The session process is the 32-bit Overwatch Launcher (tile "Overwatch Launcher", 32-bit, launch direct):
   `D 24 Load module Overwatch Launcher.exe (...): 7100400000` and `[x64-child] session: ... main_machine=0x14c`.
   wow64win init (wow64win/syscall.c:75) sets the session PEB KernelCallbackTable = wow64win user_callbacks.
2. Overwatch.exe (x64) child clones that PEB: `[Wine child] cloning PEB from initial 0x717ffd0000 (global peb=0x7700310000)` then `child_peb=0x11dcb8000`.
3. After `[win32u-first] started win32u.dll before L"ntdll.dll"` and before the child's user32 process_attach, win32u calls back LoadImage (id 15 = NtUserLoadImage):
   `[kcb] tid=04d8 teb=0x717ff70000 peb=0x11dcb8000 id=15 disp=0x70f4a89030 ...`
4. The child's EC dispatcher reads PEB->KernelCallbackTable[15] = wow64win's thunk -> Wow64KiUserCallbackDispatcher -> BTCpuGetContext on an x64 thread:
   `Exception C0000005 Address 70FF976D3C AV READ of 0` = libwow64fex+0x126d3c = Context::StoreWowContextFromState+0xc (caller BTCpuGetContext+0x184). `lived=0.61s` (fresh2: 0.75 s, same address).
   (Middle hop through wow64win/wow64 is from source reading; not symbolized.)

Why 0.2.95 (Nov 22) got further: its tile was "Battle.net Launcher.exe" under an aarch64 session (`main_machine=0xaa64` on the first clones), so the inherited table was the 64-bit user32's, which works. Same `[kcb] ... id=15` lines there, no crash.

## Fix
- loader_ios.c: capture the session exe machine with ios_initial_peb. If the session is 32-bit and the child is 64-bit (ios_child_main_machine known), set child_peb->KernelCallbackTable = NULL. The child's user32 sets its own in process_attach. Aarch64 sessions unchanged.
- signal_arm64_ios.c KeUserModeCallback: if the current PEB has no table, log `[kcb-table] ... refused` (first 20) and return STATUS_NOT_IMPLEMENTED instead of jumping to NULL[id]. win32u LoadImageW then returns 0 (cursoricon.c:787).
- Risk: the early LoadImage calls (cursors) return no image. Unknown if Overwatch cares. A missing cursor would be the visible sign.

## Workaround to test without a build
Launch from the Battle.net Launcher tile (like 0.2.95), not the "Overwatch Launcher" tile. Unproven on 181.

## Test
OW2 run from the "Overwatch Launcher" tile: expect `[kcb-table] 64-bit child ...` and `refused` lines, no AV at libwow64fex+0x126d3c. Plus one golden game.
