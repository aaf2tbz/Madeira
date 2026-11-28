# dxgi-usage

Engine review 2026-11-28, batch 4, area DXMT. Marker `ml-erE150`.
Apply from the Madeira root: `patch -p1 < dxgi-usage.patch`.

## What
IDXGIResource::GetUsage always answered 0. It now reports CPU access (dynamic / read-write) and the shader-input, render-target and unordered-access flags from the resource's own desc, as upstream DXMT does.

## Why
- dxmt/src/d3d11/d3d11_resource.hpp:293-299 (pristine): `virtual HRESULT GetDXGIUsage(...)` ... `*pUsage = 0;`.
- Upstream 3Shain/dxmt 25ea28f "feat(d3d11): properly implement `GetDXGIUsage`" replaces it with the flags above (read with `git show 25ea28f` in scratchpad/repos/3Shain_dxmt.git).
- `desc` is the TResourceBase member of type tag::DESC1 (:336), set in the constructor (:195), so Usage and BindFlags are there for buffers and textures.

## Games
R.E.P.O. (Unity): FINDINGS.md lists GetUsage as a black-screen lead. Unproven: the R.E.P.O. probe crash is the queued probe bug (repo-backbuffer-probe-v2), not this.

## Off switch
```
env.MADEIRA_DXGI_USAGE = 0
```

Online: https://github.com/3Shain/dxmt/commit/25ea28f

## Credit
Marc-Aurel Zent (CodeWeavers), 3Shain/dxmt 25ea28f, LGPL-2.1-or-later like the DXMT file it patches (dxmt/LICENSE). Not BCD.

## ConfigCatalog
New env key `env.MADEIRA_DXGI_USAGE` (bool, default 1, source dxmt/src/d3d11/d3d11_resource.hpp): the build thread regenerates ConfigCatalog.

## Test
No log line. A Unity/R.E.P.O. -dx11 retest; behaviour only. With env.MADEIRA_DXGI_USAGE = 0 the old answer (0) comes back.

## Needs rebuild of
DXMT PE side (d3d11.dll / dxgi path, ARM64EC and i386).
