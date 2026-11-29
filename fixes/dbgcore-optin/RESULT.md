# RESULT: dbgcore-optin (laptop wrote it, 2026-11-29T22:56Z; second review by a separate reviewer)

Patch: fixes/dbgcore-optin/dbgcore-optin.patch, `patch -p1` at the source root. It applies at fuzz 0 on 0.2.181 (the laptop's 181 tree). For 183.

## What it does
- **wine/dlls/dbgcore** (new: Makefile.in, dbgcore.spec, main.c): a stub dbgcore.dll.
  - MiniDumpWriteDump and MiniDumpReadDumpStream return FALSE with last error HRESULT_FROM_WIN32(ERROR_NOT_SUPPORTED) (0x80070032). ReadDumpStream also clears its out pointers.
  - One `[dbgcore] stub:` ERR line on the first MiniDumpWriteDump.
  - It does NOT forward to dbghelp: in such a game "dbghelp.dll" is the game's own copy, which forwards back to dbgcore, so a forward would loop.
- **wine/configure.ac + wine/configure**: `WINE_CONFIG_MAKEFILE(dlls/dbgcore)`, plus `enable_dbgcore` and `wine_fn_config_makefile dlls/dbgcore enable_dbgcore`, the same pattern as dbgeng.
- **build/wine-pe/build-modules.sh**:
  - `dbgcore` is added to GAME_MODULES (not farm-modules.txt).
  - A case entry installs it as **dbgcore-optin.dll** in app/Madeira/arm64ec-windows.
  - A build tree configured before this module existed is configured once more with the same options. It checks the top-level Makefile for `dlls/dbgcore/` rules.
- **build/windows-runtime/targets.py**: dbgcore-optin.dll → module dbgcore.dll, like d3d9-wined3d. Without this, `targets.py arm64ec list` raises "No source owner" once the file is in the farm (found by the reviewer, fixed, and tested with a small Python call).
- **app/Madeira/WineProcessBridge.m**: madeira_link_dbgcore, in the per-session setup next to the d3d9 = wined3d link.

## Opt-in (the switch)
- `dbgcore = stub` in madeira.cfg or the **game's own config lines** (madeira_cfg_get reads the game lines), or env MADEIRA_DBGCORE=stub.
- In an ARM64EC (x64) session it links system32\dbgcore.dll and sysx64\dbgcore.dll → <bundle>/arm64ec-windows/dbgcore-optin.dll.
- Without the setting, the session removes only its own old links (target name dbgcore-optin.dll). A real dbgcore.dll file is never touched, and no farm has a dbgcore.dll, so every other game is unchanged.
- Off = remove the line. For DR. MATBEN, add `dbgcore = stub` to its game config or recommended list. I did not add a GameRecommendations entry: there is none for 2907670 in 181.

## Compile
- wine/dlls/dbgcore/main.c: llvm-mingw syntax compile for x86_64, arm64ec, i686 and aarch64 with 0 warnings, plus an arm64ec `-c -Wall` object build.
- Not linked: winebuild needs the configured Wine build tree on the PC.
- WineProcessBridge.m: iOS clang syntax compile, with the warning set identical before and after.
- build-modules.sh: `bash -n` OK.

## Second review: PASS WITH NOTES
1. The spec lines match Wine's dbghelp.spec (5 and 7 args). MODULE/SOURCES is enough, because kernel32 and ntdll are default imports. `%04lx` is right for the DWORD.
2. The stub cannot loop. The storm in REVIEW.md (dll-missing dbgcore x108, find_forwarded_export dbgcore.MiniDumpWriteDump x2774, c06d007f x15360) comes from the missing forward target, so a present dbgcore should stop it. A Wine-built file in system32 loads (unix loader load_builtin falls back to the file found).
   - **Unproven:** whether UE copes with FALSE, and whether those exceptions caused the stack overflow (REVIEW.md says the same). Only a retest will show it.
3. The build-modules names[] and install loop are right. The reconfigure check matches makedep's `dlls/dbgcore/all:` rule and runs once.
   - The targets.py gap was fixed (above).
   - The built DLL is not in this patch: the PC builds it with build-modules.sh and commits app/Madeira/arm64ec-windows/dbgcore-optin.dll.
4. WineProcessBridge.m: it is called per session before Wine starts, and use_arm64ec is in scope. The dead-link cleanup runs before it. ARM64 sessions only remove the links, and syswow64 is untouched.
5. **ConfigCatalog regen needed**: the madeira.cfg `dbgcore` key and env.MADEIRA_DBGCORE.

## Not in this patch (open)
- LogSummary.swift: REVIEW.md asks to stop counting dbgcore.dll as harmless when `find_forwarded_export ... dbgcore.MiniDumpWriteDump` appears. Not done here, to keep one approach per problem; say if you want it.
- mfplay.dll (the movie warning only) is not handled.

## Retest
DR. MATBEN with `dbgcore = stub`.
- Pass: no `[dll-missing] dbgcore.dll` and no c06d007f storm. One `[dbgcore] stub:` line, `[WineProc] dbgcore = stub: 2 link(s)`, and no 0xC00000FD at about 59 s.
