# REVIEW unity-vdcfg-1 (author's check, Nov 29) — needs laptop typecheck + independent second review

- Applies clean with patch -p1 --dry-run on the 0.2.180 files; also after delphi-x87-1 (fuzz).
- Reuses launchWindowsPath/hostURL/isBatch/servicesScript/MadeiraConfig.get/LogStore.shared.log exactly as epicParent and the delphi-x87 helper do. FileManager.fileExists on a host path is cheap.
- Per-launch hygiene: set or unset on every launch (like MADEIRA_FEX_AVX), key added to per_launch[] (so the game's/our value beats a madeira.cfg line, and the cfg line is only ignored when we set it; we skip setting when cfg has the key), and unsetenv at session end next to FEX_X87REDUCEDPRECISION.
- Reviewer: check-frontend script (not in the source copy I have) requires every applyEnvironment key in per_launch: done. Check the bridge's per_launch array size is computed by sizeof (it is), so no count to bump.
- Not covered: Unity games whose UnityPlayer.dll is not beside the launch exe; Steam Dock games (Dock has its own launch path).
- Behaviour risk limited to Unity players; verified for one game on device only through the config line.
Verdict: PASS pending compile and a golden Unity game run.
