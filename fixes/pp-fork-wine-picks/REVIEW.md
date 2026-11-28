# pp-fork-wine-picks: Wine patches from Playport FORKS (not Playport main)
Read in code (full patch text) and `git apply --check` against our Wine 11.22 tree (strict, 0011 strict; 0003 needed -C1 and I checked its placement by diff). NOT compiled, NOT run. Needs the laptop compile check and second review.
Apply in order 0001..0010 and 0011. Do not apply the original mmdevapi 0072 (0011 replaces it, adds the off switch).

| # | What | From | Why we want it |
|---|------|------|----------------|
| 0001 | `__C_specific_handler`: a target unwind stops at any scope record of the same `__try` (clang splits one `__try` into several records) | PavelDemyanov (playport issue #58), carried by Pustoy-inside | Baldur's Gate 3 crashed starting a level: rethrow unwind ran cxx_catch_cleanup early, `_FindAndUnlinkFrame` hit a NULL list head. Generic Wine bug, same on our Wine; BG3 is in the RE4/Raft/BG3 thread. |
| 0002 | `CreateRemoteThreadEx` waits (up to ~1 s) until the new thread's TEB shows (i386 only, current process) | Pavel, via Pustoy-inside | On iOS a thread Mach-suspended before its init_thread never runs; Half-Life 2 sat 60 s black. Only affects i386 builds. |
| 0003 | dsound keeps 6 device periods queued, not 3 (i386 only) | Pavel, via Pustoy-inside | HL2 crackle from our drifting 10 ms audio timer. 64-bit untouched. |
| 0004-0008 | d3dx11 `CreateShaderResourceViewFromMemory`, BC7 load in d3dx, d3dx10/11 BC7 DX10 header path, texture-load failure diagnostics | Kao953 (HungYuKao) | Mega Man Legacy Collection 2: stub returned E_NOTIMPL, font width 0, divide by zero. Any game using those d3dx11 calls. Copies BC7 blocks only (decode not built, E_NOTIMPL on conversion). |
| 0009 | spatial audio update starts from a silent buffer | Kao953 | DRAGON QUEST VII Demo: noise grew to 5x full scale because the iOS driver returns the same buffer each period. Real bug, any spatial-audio game. |
| 0010 | KUSER_SHARED_DATA.NtSystemRoot = `C:\windows` (server/mapping.c) | Kao953 | Our app never runs wineboot, so it is empty; FF Resonance Demo builds `\System32\wintrust.dll` from it and stops. Check ours is empty before relying on it. |
| 0011 | IAudioClient3 shared-mode engine period at least 40 ms | Kao953, off switch added by me | Godot 4 games got ~16 % of their music (buffer = one 10 ms period, iOS callback wants ~21 ms). Behaviour change for every IAudioClient3 client, so: `env.MADEIRA_PP_OFF = audioclient3-period` (or `all`). |

Licence: Wine LGPL-2.1+, patch authors kept in the From: lines. Forks' own licences are unchecked but these are patches to Wine.
Clash check: no other pending-prs touch dlls/dsound, d3dx*, ntdll/unwind.c, msvcrt/except.c, kernelbase/thread.c (grep; the build zip's madeira-build-11.22.patch touches dlls/mmdevapi, check that 0009/0011 hunks still place).
Risks: 0002 and 0003 are i386 only. 0001 changes unwinding for every arm64ec/x64 program using SEH; it is Wine-generic and well argued, but run a SEH-heavy game before shipping.
Dropped from the same forks and why: see plans/playport-fork-diffs-2026-11-28.md.
