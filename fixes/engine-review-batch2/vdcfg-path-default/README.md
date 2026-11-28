# vdcfg-path-default (engine review E115)

## What
QueryDisplayConfig now lists the virtual monitor's one path by default, so it agrees with GetDisplayConfigBufferSizes ("1 path, 2 modes"). Before, it answered "success, 0 paths" unless a game's config set `env.MADEIRA_VDCFG_PATH = 1`. The code that lists the path, and that answers DisplayConfigGetDeviceInfo for it, already exists. Only the default changes. The `[vdcfg-mismatch]` hint text now matches the new default.

## Why
- `build/win32u-unix/sysparams_ios.c:3841-3850` (pristine 0.2.180): this comment explains the disagreement. GetDisplayConfigBufferSizes counts the source-less virtual monitor, but QueryDisplayConfig skips it. An engine that sizes its fullscreen window from QueryDisplayConfig then builds a one-pixel window, and its swapchain creation fails.
- `sysparams_ios.c:3851-3863`: `ios_vdcfg_path_enabled` was on only for `1/on/true/yes`. Off was the default.
- `sysparams_ios.c:4196-4198`: QueryDisplayConfig lists the source-less virtual monitor only when the key is on.
- `sysparams_ios.c:4291-4300`: this code prints the `[vdcfg-mismatch]` line.
- `sysparams_ios.c:9212-9217`: this comment says that without the key, Unity reads 0x0 for the target's preferred mode (REPLACED: white screen).
- R.E.P.O. log (finding E115 link): `/mnt/project-files/logs/game-runs-2026-11-25-0299/_device-logs/REPO.exe-2026-11-24_00-01-32.txt` line 19815: "[vdcfg-mismatch] QueryDisplayConfig flags=0x4 answered success with 0 paths 0 modes ... after GetDisplayConfigBufferSizes said 1 paths 2 modes". I took this quote from the finding's link and did not reopen the log.
- `app/Madeira/GameRecommendations.swift:2662`: Trails in the Sky 1st Chapter already opts in with `env.MADEIRA_VDCFG_PATH = 1`.
- `app/Madeira/ConfigCatalog.generated.swift:948`: the catalog default is "0".

## Games
- R.E.P.O. (Unity): confirmed that it hits the mismatch (log above). Not proven that the mismatch causes its white or black screen.
- REPLACED and the Trails configs that already set `= 1`: no change for them.
- Grounded: unproven (no full log here).
- Every other game that calls QueryDisplayConfig now gets one path instead of none. **Medium risk.** The finding asks for a golden-games pass before this ships.

## Off switch
```
env.MADEIRA_VDCFG_PATH = 0
```
`0`, `off`, `false` or `no` gives the old answers (0 paths). Unset, `1`, or any other value means on. The value is read once per process and cached (`static int on`).

ConfigCatalog note: `env.MADEIRA_VDCFG_PATH` is an existing key, but its default changes from "0" to "1". The note should read: "Default on: QueryDisplayConfig returns the virtual monitor's one path ... 0: success with no path, as before." The build thread regenerates the catalog.

## Online
I searched WineHQ for QueryDisplayConfig returning 0 paths while GetDisplayConfigBufferSizes counts 1. Nothing matches the source-less-monitor case. The closest hit does not match: https://list.winehq.org/mailman3/hyperkitty/list/wine-bugs@winehq.org/message/CWIMSDLURYANGF7YNWQVO6PASBMP6N3K

## Credit
None. All code is Madeira's own. The finding calls sysparams_ios.c a BCD file, so this README describes the code and does not quote it.

## Test
In a game log on the iPad:
- One line per process: `[vdcfg] ml-erE115 MADEIRA_VDCFG_PATH=unset (default on): QueryDisplayConfig lists the virtual monitor's path ...`
- `[vdcfg] QueryDisplayConfig flags=... -> 0, 1 paths 2 modes` (it said 0 paths before).
- No `[vdcfg-mismatch]` line. If one still appears, it now says "MADEIRA_VDCFG_PATH is on, yet no path was listed".
- With `= 0`: `[vdcfg] ml-erE115 MADEIRA_VDCFG_PATH=0: ... skips the virtual monitor, as before`, and the mismatch line returns.
- R.E.P.O.: check whether the screen is still white or black.

## Needs rebuild of
win32u (build/win32u-unix). The patch has no app change. Regenerating the catalog (app) is optional.
