# REVIEW: render-pass-emul

## Self-review
- File: madeira-d3d12/src/pe/madeira_d3d12.c only (4 hunks: struct mad_list fields, list_Reset, the new functions after list_ResolveSubresource, two vtable lines).
- New struct mad_list fields are zero from calloc (F:21018 and the other list allocations F:12185, F:14253) and are reset in list_Reset.
- The new functions call only list_* functions defined above them (F:19859, F:19875, F:19895, F:20600) and the stubs from madeira_d3d12_stubs.h:750-755 for the off case. The vtable slot types match the existing pattern (`(void *)` casts like the other list_* entries).
- Semantics compared with vkd3d-proton (README, Online). Differences on purpose: no attachment-level resolve (a separate MC_RESOLVE pass, as ResolveSubresource already does), no depth/stencil resolve, no partial-rectangle resolve, DISCARD as PRESERVE.
- Clears go through the existing ClearRenderTargetView / ClearDepthStencilView, so they become the pass's Clear load action through the existing pending-clear path when the targets match.
- Applies cleanly: yes, on pristine (no offset) and on batch 1 + batch 2 (offsets 23-107, no fuzz). arg-ring-grow-check (batch 3) adds a field to struct mad_list some lines above mine; both orders apply with no fuzz. Also stacked with the other batch-3 madeira_d3d12.c folders and my other three, both orders.
- Host check: host-test/run.sh compiles the patched mad_rp_emul_on, mad_rp_binds, mad_rp_note_resolve, list_BeginRenderPass, list_EndRenderPass and the new mad_list fields (extracted) with clang -Wall -Wextra; the render-pass types are declared in the harness after Wine's include/d3d12.idl (the DXMT native header has none), and the list_* calls are recorders. Cases: CLEAR + RESOLVE colour, NO_ACCESS colour (skipped, packed), PRESERVE colour, CLEAR depth -> `OM(2:a0,c0, ds d0) CRT CDS RES`; resolve uses the copy made at Begin; SUSPENDING -> no resolve; RESUMING -> no clears, resolve; End without Begin -> nothing; DstX != 0 -> no resolve, logged. With `MADEIRA_D3D12_RENDER_PASS=0` both calls reach the stubs. 0 warnings, `ok` both ways.
- Not checked: full-file compile (the real llvm-mingw d3d12.h must provide D3D12_RESOLVE_MODE_AVERAGE and the render-pass types; the stubs header already uses the types, stubs.h:750), device run, any game.

## Laptop compile: pending

## Second review: pending
