# rs-heap-flags (engine review E056, marker ml-erE056)

## What
D3D12 root signatures carry a flags word. Two of its bits, CBV_SRV_UAV_HEAP_DIRECTLY_INDEXED (0x400) and SAMPLER_HEAP_DIRECTLY_INDEXED (0x800), are how a Shader Model 6.6 shader is allowed to use `ResourceDescriptorHeap[]` / `SamplerDescriptorHeap[]` (bindless). Madeira never read that word, so Metal Shader Converter always got a root signature with no flags. This patch reads the word and keeps only those two bits. It passes them through the field the ABI already had for this (`root_flags`, which until now was "reserved, must be 0"). The unix side then hands them to MSC. The shader caches (PE and unix) include the bits in their keys only when they are set, so no existing cache entry is invalidated.

Not done, on purpose: descriptor-range flags and root-descriptor flags (unix F:1814 / F:1835 stay `None`). The review says MSC "uses them for layout". I found nothing in the MSC headers or online that confirms this, so they are left out until there is evidence. The other root-signature bits (DENY_*_ROOT_ACCESS and so on) are not passed either.

## Why (pristine 0.2.180)
- madeira-d3d12/src/unix/madeira_ir_unix.mm:1876 `desc.desc_1_1.Flags = IRRootSignatureFlagNone;`
- madeira-d3d12/src/madeira_ir_abi.h:169 `uint64_t root_flags;        /* in: reserved, must be 0 */`
- madeira-d3d12/src/pe/madeira_d3d12.c:15676-15685: device_CreateRootSignature_impl reads RTS0 offsets 0, 4, 8, 12 and 16, but not 20. Only the deserializer reads it (F:16061 `flags    = rs_rd(p, n, 20, &bad);`).
- F:18221-18236 mad_fill_convert_inputs never sets a->root_flags. F:17020 `mad_sc_feed_u64(&h, a->root_flags);` already hashes it, so with 0 the PE keys stay the same.
- The MSC 4.0.1 header third_party/metal-shader-converter/include/metal_irconverter/ir_root_signature_flags.h:35-36 has `IRRootSignatureFlagCBVSRVUAVHeapDirectlyIndexed = 0x400`, `IRRootSignatureFlagSamplerHeapDirectlyIndexed = 0x800`. These are the same values as D3D12.
- The runtime already binds the heaps where MSC expects them: F:8749 `/* kIRArgumentBufferBindPoint 2, descriptor heap 0, sampler heap 1. */` and F:8811-8817 (srv heap at buffer 0, sampler heap at 1). This matches metal_irconverter_runtime.h:734-735 (`kIRDescriptorHeapBindPoint = 0`, `kIRSamplerHeapBindPoint = 1`). So the flag is the missing piece on the conversion side. Whether heap-indexed shaders then render correctly is **unproven**.

## Games
Subnautica 2 (UE5): inferred / unproven. Its logs show `Max supported Feature Level 12_0, shader model 6.6` and the `D3D12.Bindless.*DescriptorHeapSize` CVars being set (games/subnautica-2/logs/*). No line in those logs shows that bindless is actually enabled, or that a conversion failed because of heap indexing. This applies only to root signatures that set 0x400/0x800 (SM 6.6 bindless). Every other root signature sends 0, as before.

## Off switch
```
env.MADEIRA_D3D12_RS_HEAP_FLAGS = 0
```
"0" sends no flags, as before. Unset or "1" (or any other value) passes the two bits. The value is read once, on the first CreateRootSignature.

ConfigCatalog: new env key MADEIRA_D3D12_RS_HEAP_FLAGS (default on). The build thread needs to regenerate the catalog.

## Online
- Apple's MSC page (https://developer.apple.com/metal/shader-converter) lists "SM6.6 | Dynamic resources" as supported. It does not mention the flags.
- The D3D12 flag definitions: https://learn.microsoft.com/en-us/windows/win32/api/d3d12/ne-d3d12-d3d12_root_signature_flags and the SM 6.6 dynamic-resources spec https://microsoft.github.io/DirectX-Specs/d3d/HLSL_SM_6_6_DynamicResources.html
- I found no report of MSC users running into this. No code was copied from anywhere.

## Credit
None (own code). The values come from the bundled MSC header.

## Test (iPad log)
- For a UE5 / SM 6.6 title: fewer `ml1049 ...` converter or pipeline errors, and fewer `lazy pipeline failed` lines (with lazy-fail-log) than before.
- With `env.MADEIRA_D3D12_RS_HEAP_FLAGS = 0` the result should match the old build.
- Check the failed-shader dump in Documents/madeira-failed-shaders before and after.
- No new log line is added.

## Needs rebuild of
madeira-d3d12 (both the PE DLL and the unix side madeira_ir_unix.mm)
