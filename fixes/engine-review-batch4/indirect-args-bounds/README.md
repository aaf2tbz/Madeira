# indirect-args-bounds (engine review E219, marker ml-erE219)

## What
ExecuteIndirect recorded MaxCommandCount records, and the replay stepped through `offset + k*stride` with no check against the argument buffer's size. A call whose records run past the end of the buffer made the GPU read past it (a Metal validation fault or a GPU fault). Now, when the call is recorded, the record count is cut to the records that fit in the buffer. A call where not even one record fits is skipped. The first 4 such cuts are logged. The same math is already used by the ind-count diagnostic path.

## Why (pristine 0.2.180, madeira-d3d12/src/pe/madeira_d3d12.c)
- 10435 `if (!c->u.ind.args || !c->u.ind.args->buffer) { e.skipped++; break; }` is the only check in replay, then 10441 `t.u.ind.off = c->u.ind.off + (UINT64)k * c->u.ind.stride;`.
- 9750-9751 (mad_ic_encode) already clamps: `e->ic[i].off + rec > r->size` drops, and `(UINT64)(count - 1) * stride + rec > r->size - e->ic[i].off` cuts the count.
- 20450 `if (max_count > 8192) ...` is the only cap at record time; 20455-20456 store off, count and stride (default 16/20/12, the same record sizes used here).
- The offsets go to the resource's own buffer with no base offset (9080, 9087, 10099, 10224 `indirect_args_offset = c->u.ind.off ...`), so `r->size` (1191) is the right bound.
- The cut also covers exec_indirect_rest and the fast path, which read c->u.ind.count (10224, 10236).

## Games
None reported (E219 is inferred). Every ExecuteIndirect title passes through this code. Valid D3D12 calls keep their records inside the buffer and see no change.

## Off switch
```
env.MADEIRA_D3D12_INDIRECT_BOUNDS = 0
```
"0" issues every record as before. Unset or any other value: the new check. Read once. ConfigCatalog note: new env key MADEIRA_D3D12_INDIRECT_BOUNDS (bool, default 1, Direct3D 12) for the build thread to regenerate.

## Online
Nothing Madeira-specific found (search: vkd3d-proton ExecuteIndirect argument buffer out of bounds). The D3D12 docs for ExecuteIndirect: https://learn.microsoft.com/en-us/windows/win32/api/d3d12/nf-d3d12-id3d12graphicscommandlist-executeindirect. The review's online check (E219 onote) found nothing either.

## Credit
None (own code; the math mirrors Madeira's own mad_ic_encode).

## Test (iPad log)
- Normally nothing new.
- If a game sends records past the buffer: `[madeira-d3d12] ml-erE219 ExecuteIndirect: N records of S bytes at offset O do not fit the B-byte argument buffer; issuing K` (at most 4 lines), instead of a GPU fault.

## Needs rebuild of
madeira-d3d12 (PE side)
