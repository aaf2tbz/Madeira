# string-probe (BD2 installer garbled file names) — log-only probe

Patch: string-probe-1.patch (applies with patch -p1 on the 0.2.180 tree; dry-run OK on wine/dlls/kernelbase/loader.c and file.c from madeira-0.2.180-b-wine-dlls-1.zip).
Changes only Wine kernelbase (loader.c, file.c). Pure logging: no return value, buffer or flow changes.

Why: BD2StarterSetup.exe (official NeoWiz installer, signed) shows "Error: Path not fpund." / "Hile not fpund." and loads `D:\windows\systdm32\thell320dll.dll` (should be `C:\windows\system32\shell32.dll`). Same on iPhone and iPad, same with SMC_HOT_PAGE=0, JIT_SHORTCUT=0, FEX_MULTIBLOCK 0/1, FAULT_GUARD_RATE=1. 32-bit notepad error text is clean. Cause: UNPROVEN.

What it logs (ERR channel, so it shows without WINEDEBUG changes), max 40 lines:
- `[strprobe] LoadLibraryExA ... text="..." hex=...` = the bytes the program passes in
- `[strprobe] GetSystemDirectoryA result=N text= hex=` = what Wine gave back
- `[strprobe] GetModuleFileNameA(exe|mod) ...`

Reading it: if GetSystemDirectoryA shows `C:\windows\system32` clean and the LoadLibraryExA name is already garbled, the garbling is in the installer's own code path (its code run by FEX). If GetSystemDirectoryA itself is already garbled, it is Wine/FEX-side.

Off switch: env.MADEIRA_STRING_PROBE = 0 (read once, first probe call). Default on, cap 40 lines.
Build: queued for the build thread (rule 0c). Needs: laptop compile check + second review before it goes in. Not built, not device-tested.
Ship only if the no-build trace (+module,+file) is inconclusive; it is harmless otherwise.
