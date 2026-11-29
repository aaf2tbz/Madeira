# wine-reloc-imagebase (for 0.2.183)

Online: https://github.com/metalsharp/MetalSharp-Wine/commit/cc3b6701b (Avery Felts, Nov 27 2026, part of MetalSharp-Wine's "Overwatch starts" set, Wine patch 0216). Licence LGPL-2.1, same as Wine. Not BCD.

What it does: after ntdll's PE-side loader relocates an image (perform_relocations in dlls/ntdll/loader.c), it writes the base the image was loaded at into OptionalHeader.ImageBase, as Windows does. Programs that compute addresses as ImageBase + RVA then read the right place. MetalSharp's case: Overwatch's protection walks the export names of Steam's tier0_s64.dll that way. tier0 prefers 0x6ffff2a80000, which is inside Wine's own DLL range, so it gets relocated, and the names were read from unmapped memory: a crash at 0x6ffff2afdf48 on every match.

Our tree: the unix side already forces the base for images it relocates (virtual_ios.c, noted in the OW2 thread on Nov 28). The PE-side relocation path didn't, and this patch closes that gap.

Off switch: env.MADEIRA_RELOC_IMAGEBASE = 0 (read once per process with RtlQueryEnvironmentVariable_U, like MADEIRA_WIN32U_ATTACH_FIRST).

Base: zips/wine from 0.2.180 (the wine folder of the 0.2.181 source isn't on the project mount). Applies with patch -p1 in the wine tree (checked). Not compiled, not device-tested.

Games: OW2 (the tracked crash class). Unproven for our OW2 logs, because no 0.2.180+ OW2 match log exists yet.
