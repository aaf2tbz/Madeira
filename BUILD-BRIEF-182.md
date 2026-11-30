# BUILD BRIEF: 0.2.182 (iPad + iPhone), from the laptop, Nov 29

This is a delta on top of 0.2.181: one script, 7 steps. It was checked on the laptop against 0.2.181, built as clean 0.2.180 (the PC copy) + `apply-all-0.2.181.sh`. The Swift files of that tree are byte-identical to the `orig/` files in the stores-big-picture-menu and version-in-settings branches. The PC does the build.

## 0. Get it
`git fetch origin fix/build-0.2.182 && git worktree add ../build-0.2.182 origin/fix/build-0.2.182`
Contents:
- `apply-delta-0.2.182.sh`
- `build-0.2.182/steps.tsv` (order + off switches)
- `build-0.2.182/patches/01..07`
- this brief

**23:00Z (Cameron): wine-linux is OUT of 182** (parked until the rootfs is hosted here, the notices are added and the stuck-game case is fixed). Steps wine-linux and wine-linux-fixes removed; atomic-byte is now step 06 (still build/fex-patches/0029). Re-tested: 6 ok on a fresh 181 copy (23:05Z: kcb-table added as step 07: 7 ok); Swift typecheck 0 new errors.

## 1. Apply (on a copy of the 0.2.181 source you built 181 from)
`./apply-delta-0.2.182.sh "<0.2.181 source root>"`
- The rules are the same as for 181: --fuzz=0, each step is reverse-checked first (SKIP if already in), and the script STOPS on any step that does not apply exactly. Log: `<root>/apply-delta-0.2.182.log`.
- It then sets MARKETING_VERSION = 0.2.182 and CURRENT_PROJECT_VERSION = 182 in all 4 target configs, so KravaSigner sees a new build.
- Laptop check: on a fresh 181 copy the script exits 0 (7 ok, 0 skipped). The result is identical to the tree that was compiled and reviewed step by step, apart from the version lines.
- If the PC's 181 tree has extra changes (for example the private ipad-hooks-id-hash patch), the script stops and names the step and file.

| # | step | off switch |
|---|---|---|
| 01 | stores-big-picture-menu | Settings > Appearance > Steam Big Picture off |
| 02 | version-in-settings | env.MADEIRA_VERSION_IN_SETTINGS = 0 |
| 03 | steam-install-check-2 (laptop's -2: walk off the main thread, once per game per run, missing folder warns, gave-up walks logged) | env.MADEIRA_INSTALL_CHECK = 0 |
| 04 | d3d12-dual-src-fallback 181-2 (with the `if (built) { MemoryBarrier(); p->rps = built; }` fix) | madeira.cfg pso-dual-src-fallback = 0 |
| 05 | halo-pool-child-reserve (8 MB of head/tail gap for a child's ntdll boot) | env.MADEIRA_POOL_CHILD_RESERVE = 0 |
| 06 | atomic-byte (FEX byte CAS / byte atomic ops; also adds build/fex-patches/0029-fexcore-atomic-byte.patch) | env.MADEIRA_ATOMIC_BYTE = 0 |
| 07 | kcb-table (OW2 181 regression: an x64 child of a 32-bit session no longer inherits wow64win's callback table; KeUserModeCallback refuses with no table) | env.MADEIRA_KCB_TABLE_FIX = 0 |

Step 06 changes FEX/ directly AND adds the same change as `build/fex-patches/0029-fexcore-atomic-byte.patch`. It was renamed from the branch's 0028, because 0028 is the 181 stack patch. Checked: 0029 reverse-applies on the result, so apply.sh treats it as applied.

## 2. ConfigCatalog (PC/Mac, not Linux)
Run `python3 build/tools/gen-config-catalog.py`. Then check that these keys are in it:
- env.MADEIRA_VERSION_IN_SETTINGS (MadeiraConfig.flag)
- env.MADEIRA_INSTALL_CHECK (MadeiraConfig.flag)
- env.MADEIRA_POOL_CHILD_RESERVE (getenv, build/ntdll-unix/virtual_ios.c)
- env.MADEIRA_ATOMIC_BYTE (getenv, FEX Arm64.cpp)
- madeira.cfg pso-dual-src-fallback (mad_cfg_int_pe, madeira-d3d12)

The reviewer noted that MADEIRA_VERSION_IN_SETTINGS has no hand-written description entry yet (MADEIRA_UPDATE_CHECK has one).

## 3. Native rebuilds
- **ntdll-unix**: virtual_ios.c and loader_ios.c (halo), loader_ios.c and signal_arm64_ios.c (kcb-table).
- **madeira-d3d12 PE**: dual-src.
- **FEX, both ARM64EC (xtajit64) and WOW64**: atomic-byte. build/fex-patches/apply.sh sees 0029 as applied.
- **App**: Swift for steps 01, 02 and 03.
- No Wine PE dll changes, no DXMT, no Mesa, no DXVK / vkd3d-proton.

## 4. Segment-size check vs 181 (HARD RULE: zerofill growth < 1 MB)
This is a laptop object-level check (iOS clang -c of virtual_ios.c and loader_ios.c, before and after step 05):
- `__bss` +0
- `__data` +8 bytes (one size_t)
- `__thread_vars` +24 (one `__thread int`)
- loader_ios.o: no data change

Please also compare the linked 182 Madeira binary with the 181 one (`size -m`), especially __DATA,__bss / __common. No step adds a static array.

## 5. Package
`tools/build/package-ipa.sh`, for iPad and iPhone.

## Checked on the laptop
- **Apply**: every step applies at fuzz 0 in this order on 181.
- **Swift whole-app typecheck**: 0 new errors (only the old Squeeze one).
- **ntdll-unix**: virtual_ios.c and loader_ios.c compile with iOS clang (syntax, laptop config.h stand-in). 0 new errors and 0 new -Wall warnings, before vs after.
- **madeira-d3d12**: syntax compile with -Wall, only the 3 old warnings.
- **FEX**: Arm64.cpp compiles for ARM64EC with -DFEX_IOS_HOST=1 (0 warnings).
- **Host tests**: NOT finished. The run was stopped for low memory after 37 of 393 on the 181 baseline; 182 was not run yet. The laptop will re-run when asked.

## NOT checked
- App build / Metal step.

- WOW64 FEX compile (same file and flags as ARM64EC).
- Device runs.

## Independent second looks (a separate reviewer for each step; none written by the reviewer)
All 7 steps passed with notes. Nothing blocks the build.
- **01 stores-big-picture-menu**: the menu wiring matches the old Big Picture row. Note: on a controller, A still opens the desktop, so Big Picture is reachable by touch only. A possible later fix is `padItem(..., alt: bigPicture)`.
- **02 version-in-settings**: off restores 181, and there is no duplicate view or network check. Cosmetic: the Updates section sits under the Player ID rows, not directly under Version.
- **03 steam-install-check-2**: PASS WITH NOTES.
  - The first Play of a checked game logs one extra "did not start" run in LogRuns, because LogTrail.play runs twice.
  - Unreadable subfolders and symlinked files are skipped silently, which can undercount.
  - The 2 s cap is checked between entries.
- **04 dual-src 181-2**: reviewed 17:00Z (the -2 fix).
- **05 halo-pool-child-reserve**: PASS WITH NOTES.
  - When the pool is nearly full, main-process images and FEX tail carves stop 8 MB sooner.
  - Live CEF renderers can use up the reserve, and nothing refills it except freed ranges.
- **07 kcb-table**: PASS WITH NOTES (separate reviewer). Detection uses ios_child_main_machine (set on the child's boot thread) and the session machine captured with ios_initial_peb. Only 0x14c/0x1c4 sessions with a 64-bit child are affected, and a 32-bit child keeps wow64win's table. user32 process_attach (user_main.c:206) puts the child's table back. The refusal runs before any stack write and takes no lock; callers handle failure (cursoricon.c:788).
  - Side effect: the early register_builtins callbacks (win32u-unix class_ios.c:1356-1370) are refused, so that child's builtin classes keep hCursor=0 and it skips load_uxtheme: no cursor on builtin controls and no theming. Better than the crash.
  - BO3: no path touched. A working BO3 cannot get worse (a 64-bit child of a 32-bit session with an early callback would already crash this way).
  - Compile: loader_ios.c and signal_arm64_ios.c compile with iOS clang, warning set identical before/after, 0 errors.
- **06 atomic-byte**: PASS WITH NOTES. The CAS mask was checked against all 2^32 encodings (it matches exactly the CAS set; not CASP, LDAR, LDAXR or STLR). Semantics, Rt=31, and the off switch are fine. Notes:
  - The HandleCAS_NoAtomics byte path is probably dead on iOS (LSE).
  - The first getenv runs inside the signal handler. Existing code does the same.
  - Byte LDSMAX/LDSMIN/LDUMAX/LDUMIN still decline, as for the 2/4/8 sizes.
