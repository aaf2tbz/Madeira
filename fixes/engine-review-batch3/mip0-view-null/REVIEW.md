# REVIEW: mip0-view-null

## Self-review
- File: madeira-d3d12/src/pe/madeira_d3d12.c only (1 hunk, in mad_texture_view_id).
- The early return is before view_lock is taken, so no lock is leaked. Callers checked for 0: UAV (F:14120 -> mad_uavtex_put returns on 0, F:13513), SRV (F:16541, F:16573), ml1308 flat view (F:6651-6652 keeps the array view). 0 is the texture id a null descriptor has (F:16475 memset).
- The old log text is kept for the off case; the message counter (8) is unchanged.
- Applies cleanly: yes, on pristine (no offset) and on batch 1 + batch 2 (offset 77, no fuzz); also stacked with the other batch-3 madeira_d3d12.c folders and my other three, both orders, no fuzz.
- Host check: host-test/run.sh compiles the whole patched mad_texture_view_id (extracted) with clang -Wall -Wextra against stubs and runs it: level 1 of a 1-level texture -> id 0, Metal not called; level 0 -> a view, lock balanced. With `MADEIRA_D3D12_MIP0_VIEW_NULL=0`: the view is asked of Metal as before. 0 warnings, `ok` both ways.
- Not checked: full-file compile (no mingw toolchain), device run.

## Laptop compile: pending

## Second review: pending
