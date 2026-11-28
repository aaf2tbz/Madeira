# reloc-bounds (engine review E033, marker ml-erE033)

## What
Two loops apply DIR64 base relocations to a pool copy of an image:
- the first copy, in the mprotect(PROT_EXEC) path;
- the per-process copy (the `[child-ntdll]` path).

Both wrote at `copy + block_rva + offset` taken straight from the image, with no test against the image size. So a malformed or packed image could make them write past its copy into the next pool tenant. They now:
- keep the reloc directory inside the image. The first loop clamps the size it also stores for the later IAT-sync re-apply;
- process only the entries of a block that fit in the directory;
- skip and count a fixup whose 8 bytes are not inside the image;
- log one `[reloc]` line (at most 16 a session) when anything was skipped or cut.

Valid images take exactly the same path as before.

## Why (pristine 0.2.180 build/ntdll-unix/virtual_ios.c)
- First loop:
  - 21879-21880 read `reloc_rva`/`reloc_sz` from the copy's header;
  - 21891 `while (block < reloc_data + reloc_sz)`;
  - 21912 `uint64_t *fixup = (uint64_t *)(rw_image + block_rva + off);`, then a read and `*fixup += delta`, with no image_size test;
  - 21946 stores the same rva/size via `ios_jit_set_reloc_info`.
- Second loop:
  - 22358-22359 `reloc = rw_dest + m->reloc_rva; reloc_end = reloc + m->reloc_size;`;
  - 22373 `uint64_t *fixup = (uint64_t *)(rw_dest + block_rva + (entries[j] & 0xFFF));`, also with no test against `m->size`.
- The third loop (NtProtect IAT sync, 39269-39300) already only touches fixups inside the synced region (`fixup_rva + 8 > rgn_off_end` → skip), so it is not changed.
- Upstream Wine does the same kind of checks. In wine 11.23, dlls/ntdll/unix/virtual.c:3083 `get_data_dir( nt, total_size, IMAGE_DIRECTORY_ENTRY_BASERELOC )` refuses a directory outside the image, and 3088 `while (rel && rel < end - 1 && rel->SizeOfBlock && rel->VirtualAddress < total_size)`. History: commits 8e5f28127 ("ntdll: Add some sanity checks for invalid relocation blocks") and a257ba245.

## Games
Protected or packed exes (BO3's packed exe, Halo MCC, Denuvo titles), per the finding. Unproven: no log ties a crash to an out-of-image fixup, because the old code did not log one.

## Off switch
```
env.MADEIRA_RELOC_BOUNDS = 0
```
"0" turns all the checks off (read once), which is exactly the old loops. Any other value, or no value, keeps them on.

ConfigCatalog: new key env.MADEIRA_RELOC_BOUNDS (bool, default 1, JIT pool / image copy).

## Online
Upstream Wine checks the same bounds: https://github.com/wine-mirror/wine/commit/8e5f28127644344247056337a4eeca71f0e43322 and https://github.com/wine-mirror/wine/commit/a257ba245ae906eda977b1825c8f857e647cc947. I read them in the local wine.git clone (scratchpad/repos/wine.git, HEAD "Release 11.23"). The GitHub API was not reachable from this session. Nothing Madeira-specific was found.

## Credit
The idea of the checks follows upstream Wine (LGPL-2.1+, Alexandre Julliard). No Wine code is copied: the Madeira loops are its own code and keep their structure.

## Test (iPad log)
Only for a malformed reloc table:
`[reloc] ml-erE033 pool copy: image 0x...+0x... reloc dir 0x...+0x...: N DIR64 fixup(s) outside the image skipped, M cut(s) to the directory or image (env.MADEIRA_RELOC_BOUNDS = 0 turns this off)`
(`per-process copy` for the child path).
- Normal games print nothing new. `iOS JIT:   applied N DIR64 fixups` and `[child-ntdll] applied N DIR64 fixups` keep their counts.

## Needs rebuild of
ntdll-unix.
