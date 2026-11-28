# d3d9-texmem-full (engine review item 7, marker ml-er7)

## What
Direct3D 9 `GetAvailableTextureMem` now reports the whole video budget on unified memory. Before, it reported half, while DXGI already reports the whole budget. There is also a 64 MB floor: a game that is still under the ceiling never reads "0 MB free" or "a few MB free".

## Why
- `dxmt/src/d3d9/d3d9_texture_mem.hpp:24-25`: `if (unified)` / `bytes /= 2;`. The comment at :13 calls this "the dxgi/d3d11 mirror".
- That mirror is gone. `dxmt/src/dxgi/dxgi_adapter.cpp:344-348`: "ml1042: the unix side now returns an honest per-process video budget ... so report it whole ... halving a correct number would just starve the application of half its real budget." The code there is `pDesc->DedicatedVideoMemory = device_.recommendedMaxWorkingSetSize();`.
- ml1042 confirmed in the sources:
  - `dxmt/src/winemetal/unix/winemetal_unix.c:459-483` (`madeira_ml1042_video_budget`) computes the per-process budget. It is floored at 1024 MB (:474) or set by `vram-mb` >= 256 (:465), and never goes above Metal's figure (:476).
  - `_MTLDevice_recommendedMaxWorkingSetSize` returns it on iOS (:495).
  - The ml1075 dynamic trim floors it at 768 MB (:447).
- D3D9 reads the same call (`d3d9_device.cpp:1879`), so it was halving a number that is already honest. On the default budget a 32-bit game saw 768 MB at most. Under the ml1075 trim it saw 384 MB or less, possibly 0 (part7b-dxmt-rest.md, finding "D3D9 still reports only half").
- `d3d9_texture_mem.hpp:36`: `bytes = u >= bytes ? 0 : bytes - u;`. Before the game reaches the ceiling, the report counts down through single-digit MB to 0.

## Change
- The helper stays pure. It takes a new `bool halve_unified`:
  - false: no halving, and the floor applies.
  - true: the old code, exactly.
- The device reads `MADEIRA_D9_TEXMEM_FULL` once (a `static const bool` set by a lambda) in `MTLD3D9Device::GetAvailableTextureMem`. Both values are parsed explicitly: "0" selects the old behaviour, and "1" selects the new one. Unset or any other value gets the default, which is the new behaviour.
- How the floor works:
  - It applies only while `used` is below the ceiling. At or past the ceiling the result is still 0, as in DXVK.
  - So the i386 1024 MB cap (`d3d9_device.cpp:1866`) and `DXMT_MAX_VRAM_MB` still stop the game. They exist to keep 32-bit games inside their address space (comment at `d3d9_device.cpp:1851-1857`). A floor past the ceiling would show a polling game 64 MB forever and let it allocate without limit.
  - The floor is never above the ceiling and never above `raw_budget - used`. It never reports room the honest ml1042 budget does not have. The most it can overstate the room left under the ceiling is 64 MB.
- Why 64 MB:
  - It is the value the review suggested (part7b: "for example 64 MB, because old engines treat 0 as 'no card'").
  - Mesa st/nine keeps the same margin on 32-bit (`UINT_MAX - (64 << 20)`, commit below).
  - It is 1/12 of the smallest ml1075 budget (768 MB) and 1/16 of the i386 cap.
  - It is a whole number of MB, so the MB mask leaves it unchanged.
- "Real headroom" in the brief: I took it to mean room under the ceiling the device enforces. Measuring room against the raw budget alone would undo the 32-bit cap (see above). Less than 1 MB of room still reads 0, because the spec's mask works in whole MB.
- I updated the comments in the helper and in the device to match.

## Games
- Star Wars Battlefront II Classic: Get Help MD-AAU6-PP; Sentry GET-HELP-LOGS-347, "crashed about 74 seconds in, inside its graphics code", Nov 27.
- It crashed on the default 1536 MB budget and ran 7+ min with `vram-mb = 6144` (part7b).
- **Unproven**: no log line ties the crash to this call. Other 32-bit D3D9 games that size their texture pools from this number may be affected too (inferred).

## Off switch
```
env.MADEIRA_D9_TEXMEM_FULL = 0
```
- 0 = old behaviour: halve on unified memory, no floor.
- 1, unset or any other value = the default: whole budget plus the 64 MB floor.

**ConfigCatalog:** new key `env.MADEIRA_D9_TEXMEM_FULL` (default 1; 0 = old halving, no floor), source `dxmt/src/d3d9/d3d9_device.cpp`. The `env.DXMT_MAX_VRAM_MB` note at ConfigCatalog.generated.swift:443 quotes the old "half of recommendedMaxWorkingSetSize" comment, so the build thread should regenerate it.

## Online
- Mesa st/nine "Increase available GPU memory" (d771e0cc60a0, Axel Davy, May 2020): https://lists.freedesktop.org/archives/mesa-commit/2020-May/103612.html . I read it through the list archive because gitlab.freedesktop.org is blocked.
  - Nine reports the full video memory (`available_texture_mem <<= 20`, no halving).
  - It drops the old "UINT_MAX if >= 4096 MB" special case.
  - It raises the allocation-failure threshold from 80% to 95% used.
  - It keeps a 64 MB margin on 32-bit.
- DXVK d3d9 (https://github.com/doitsujin/dxvk, HEAD 1011dd9, Nov 26 2026), `src/d3d9/d3d9_device.cpp`:
  - `GetAvailableTextureMem` (240-253) returns `min(max(m_availableMemory, 0), 0xfff00000) & 0xfff00000`.
  - `DetermineInitialTextureMemory` (5961-5982) uses device plus system memory: the whole figure, no halving. It is capped by `d3d9.maxAvailableMemory` (default 4096), minus 8 MB reserved.
  - DXVK has no floor and reads 0 when memory runs out. This patch keeps that 0 at the ceiling and adds the floor only below it.
- Neither project halves on unified memory, so this patch matches both.

## Credit
None. No code was copied; the projects above were read for comparison only.

## Test
- Host: `python3 tests/host/check-d3d9-texmem.py` is added by this patch. No host test for this helper existed in SRC/tests or dxmt/tests (the header comment's "host tier" test was never written). It passes on the patched tree and fails on pristine 0.2.180.
- iPad: there is no new log line.
  - Run a D3D9 game (Battlefront II Classic) on the default budget. To count the calls, set `MADEIRA_D3D9_CENSUS`.
  - Watch for the earlier crash or texture shrinking. A/B against `env.MADEIRA_D9_TEXMEM_FULL = 0`.
  - `[wmt] ml1042 video memory budget = N MB` shows the number that D3D9 now reports whole: minus what the game has used, and capped at 1024 MB on 32-bit.

## Needs rebuild of
DXMT: d3d9 in both the i386 PE build and the native D3D9 frontend, because both compile d3d9_device.cpp.
