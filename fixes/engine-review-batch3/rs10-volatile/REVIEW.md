# REVIEW: rs10-volatile

## Self-review
- File: madeira-d3d12/src/pe/madeira_d3d12.c only (4 hunks, in mad_serialize_any's 1.0 branch plus its header comment).
- Sampler ranges get DESCRIPTORS_VOLATILE only (D3D12 does not allow DATA_* flags on sampler ranges); this matches the deserializer's own rule (F:16166-16168).
- Who reads the flags: the RTS0 parser's single-CBV VOLATILE bit for static-cbv (F:15834, F:15856) and the deserializer. The converter input has no flags field (madeira_ir_abi.h:145-152), so the PE and unix shader cache keys do not change. Root-descriptor flags are not read by CreateRootSignature (F:15801-15808).
- `rs10_vol` is set before the loop that uses it; the early returns before it do not use it.
- Applies cleanly: yes, on pristine (no offset) and on batch 1 + batch 2 (offset 107, no fuzz); rs-heap-flags (batch 2) touches CreateRootSignature and struct mad_rootsig, not these lines. Also stacked with the other batch-3 madeira_d3d12.c folders and my other three, both orders, no fuzz.
- Host check: host-test/run.sh compiles the patched mad_serialize_any and D3D12SerializeRootSignature (extracted) with clang -Wall -Wextra against the DXMT native D3D12 header, with MadeiraD3D12SerializeRootSignature stubbed to record the flags. A 1.0 signature with a CBV range, an SRV range, a sampler range and a root CBV gives 0x3, 0x3, 0x1 and 0x2; with `MADEIRA_D3D12_RS10_VOLATILE=0` all 0. 0 warnings, `ok` both ways.
- Not checked: full-file compile, device run, the real serializer's byte output (unchanged code).

## Laptop compile: pending

## Second review: pending
