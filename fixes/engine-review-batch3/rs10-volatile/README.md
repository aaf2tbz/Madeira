# rs10-volatile (engine review E066, marker ml-erE066)

## What
D3D12SerializeRootSignature (the 1.0 API) lifts the 1.0 description to 1.1 and serializes it as 1.1. The lift set every descriptor-range flag and every root-descriptor flag to NONE. In 1.1, NONE means "static". A 1.0 root signature means "volatile". So every range of a root signature built at run time with the 1.0 API was read back as non-volatile.

This patch lifts with the flags 1.0 implies: ranges DESCRIPTORS_VOLATILE | DATA_VOLATILE (sampler ranges DESCRIPTORS_VOLATILE only, since DATA flags do not apply to samplers), root descriptors DATA_VOLATILE. That is the same rule the file's own deserializer already uses for 1.0 -> 1.1, and the same rule the RTS0 parser applies to real 1.0 blobs.

What the flags change in this runtime: only the madeira-bcd static-cbv switch reads them (the per-range VOLATILE bit, F:15856), and the deserializer reports them back to the app. They are not passed to the shader converter (`struct madeira_ir_root_range` in madeira_ir_abi.h:145-152 has no flags field), so shader caches are not affected. CreateRootSignature does not read root-descriptor flags at all (F:15801-15808 reads only register and space for CBV/SRV/UAV parameters).

Not done: emitting a real 1.0 blob when version 1_0 is requested (the `version` argument stays ignored, F:23152).

## Why (pristine 0.2.180, F = madeira-d3d12/src/pe/madeira_d3d12.c)
- F:23105 `ranges[nr].Flags = D3D12_DESCRIPTOR_RANGE_FLAG_NONE;` and F:23112 `params[i].Descriptor.Flags = D3D12_ROOT_DESCRIPTOR_FLAG_NONE;` in mad_serialize_any's 1.0 branch.
- F:15834 (the RTS0 parser): `UINT32 rflags = stride == 24 ? rs_rd(p, n, b0 + 16, &bad) : D3D12_DESCRIPTOR_RANGE_FLAG_DESCRIPTORS_VOLATILE;   /* 1.0: volatile */`.
- F:15991-15993 (deserializer): `Converting 1.0 up to 1.1 uses the flags D3D12 defines as 1.0's behaviour: ranges DESCRIPTORS_VOLATILE (plus DATA_VOLATILE unless they hold samplers), root descriptors DATA_VOLATILE.`
- F:15856: a single-CBV range is marked volatile for static-cbv only when `rflags & D3D12_DESCRIPTOR_RANGE_FLAG_DESCRIPTORS_VOLATILE`.
- static-cbv defaults to 0 (F:4955 `mad_cfg_int_pe("static-cbv", 0)`), so with default settings nothing changes on screen.

## Games
None today (static-cbv is off by default). It matters for the Horizon Zero Dawn foliage-flicker work that static-cbv exists for: a game that builds its root signature at run time with the 1.0 API would get stale constants with static-cbv = 1 (inferred). Games that ship precompiled RTS0 blobs, or use the 1.1 API, are not affected.

## Off switch
```
env.MADEIRA_D3D12_RS10_VOLATILE = 0
```
"0" lifts with NONE, as before. Unset or any other value uses the 1.0 flags. Read once, on the first 1.0 serialization. ConfigCatalog: new env key MADEIRA_D3D12_RS10_VOLATILE (default on); the build thread needs to regenerate the catalog.

## Online
- Microsoft, Root Signature Version 1.1: in 1.0, descriptors and data are treated as volatile: https://learn.microsoft.com/en-us/windows/win32/direct3d12/root-signature-version-1-1 and https://learn.microsoft.com/en-us/windows/win32/api/d3d12/ne-d3d12-d3d12_descriptor_range_flags
- Wine's vkd3d (LGPL) uses the same rule when it converts 1.0: libs/vkd3d/libs/vkd3d-shader/dxbc.c lines 637-640, `VKD3D_ROOT_SIGNATURE_1_0_ROOT_DESCRIPTOR_FLAGS VKD3D_SHADER_ROOT_DESCRIPTOR_FLAG_DATA_VOLATILE` and `VKD3D_ROOT_SIGNATURE_1_0_DESCRIPTOR_RANGE_FLAGS (... DESCRIPTORS_VOLATILE | ... DATA_VOLATILE)` (https://github.com/wine-mirror/wine/blob/master/libs/vkd3d/libs/vkd3d-shader/dxbc.c). Read only; no code taken.

## Credit
None (own code).

## Test (iPad log)
- No new log line. To see an effect, run a game with madeira.cfg static-cbv = 1 and perf-log on: the `[static-cbv] present #...` summary (F:5085-5089) should count the descriptors of run-time 1.0 root signatures under "of VOLATILE ones" instead of "of ranges not marked VOLATILE".
- A game that calls D3D12CreateVersionedRootSignatureDeserializer on such a blob now gets VOLATILE flags back at 1.1 (as on Windows).
- With `env.MADEIRA_D3D12_RS10_VOLATILE = 0` it behaves as the old build.

## Needs rebuild of
madeira-d3d12 (PE DLL only)
