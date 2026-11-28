# dxmt-so-queries

Engine review 2026-11-28, batch 4, area DXMT. Marker `ml-erE149`.
Apply from the Madeira root: `patch -p1 < dxmt-so-queries.patch`.

## What
CreateQuery1 returned E_NOTIMPL for D3D11_QUERY_SO_STATISTICS and its STREAM0-3 forms. They are now created as dummy queries that answer zeros at once, the same way this tree already handles PIPELINE_STATISTICS. Begin/End ignore them in both contexts.

## Why
- dxmt/src/d3d11/d3d11_device.cpp:1137-1164 (pristine): no SO_STATISTICS case; `ERR("CreateQuery1: query type not implemented: ", ...)` / `return E_NOTIMPL;` at :1163-1164.
- PIPELINE_STATISTICS is a MTLD3D11DummyQuery (:1159-1161), ignored in Begin/End (d3d11_context_imm.cpp:384, :441; d3d11_context_def.cpp:322, :369) and answered with zeros + S_OK in GetData (d3d11_context_imm.cpp:515-519). The patch adds the five SO cases to exactly those places.
- Upstream 3Shain/dxmt 8c92822 adds the same query types. It makes them event queries but its GetData returns zeros + S_OK without looking at the event, so the visible result is the same. I used the dummy-query form because our immediate context has no `coherent_event_` (grep), which that upstream hunk uses.

## Games
Deep Rock Galactic and Grounded on -dx11 (UE4). Hardening only: logs/black-screen-2026-11-28/FINDINGS.md says DRG works on -dx11 and Grounded's black screen is on D3D12. No log in logs-local has "query type not implemented" (grep). Unproven.

## Off switch
```
env.MADEIRA_DXMT_SO_QUERY = 0
```

Online: https://github.com/3Shain/dxmt/commit/8c92822 (branch fix/coherent-event). cedbd05 (coherentEventCompletion) is NOT ported.

## Credit
Feifan He (CodeWeavers), 3Shain/dxmt 8c92822, LGPL-2.1-or-later (dxmt/LICENSE). Re-done against our code, not copied hunk by hunk. Not BCD.

## ConfigCatalog
New env key `env.MADEIRA_DXMT_SO_QUERY` (bool, default 1, source dxmt/src/d3d11/d3d11_device.cpp): the build thread regenerates ConfigCatalog.

## Test
With the switch at 0, a game that asks for SO stats logs `CreateQuery1: query type not implemented: 9` (or 10-14). With the default, that line is gone.

## Needs rebuild of
DXMT PE side (d3d11.dll, ARM64EC and i386).
