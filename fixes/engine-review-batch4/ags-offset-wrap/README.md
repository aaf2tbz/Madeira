# ags-offset-wrap (engine review E218, marker ml-erE218)

## What
The AGS rewrite pre-scans the parts of a DXBC shader container. Its first bound check for each part offset added 8 to a 32-bit offset in 32-bit math. An offset near 4 GB wrapped to a small number, passed the check, and the next line read the part size from far outside the buffer. The check now adds in 64-bit math (`8ull`), as the next line already does.

## Why (pristine 0.2.180, madeira-d3d12/src/unix/madeira_ags.cpp)
- 394 `uint32_t off = rd32(d + 32 + 4 * i);`
- 395 `if (off + 8 > len) return 0;` (32-bit sum; `off` is uint32_t)
- 396 `uint32_t sz = rd32(d + off + 4);` reads before the 64-bit check at 397 `if (off + 8ull + sz > len) return 0;`
- The rebuild loop at 430 reads the same offsets again; it runs only when the pre-scan accepted all of them.

## Games
None reported. Only a corrupt or hostile container reaches it; real games should never send one. Safety fix only.

## Off switch
None. Valid containers take the same path as before (the result differs only when the 32-bit sum wrapped). Precedent: arg-ring-grow-check (crash path, no behaviour to restore).

## Online
LLVM's DXContainer parser bounds-checks part offsets the same way: https://llvm.googlesource.com/llvm-project/+/refs/heads/main/llvm/lib/Object/DXContainer.cpp. Nothing found for Madeira's AGS pass (it is Madeira-local).

## Credit
None (own one-line change).

## Test (iPad log)
Nothing new in normal play. AGS shaders convert as before.

## Needs rebuild of
madeira-d3d12 (unix side, madeira_ir_unix / the shader service that links madeira_ags.cpp)
