# REVIEW: wine-reloc-imagebase

Status: WRITTEN, needs the laptop compile check and a second review.

Check:
1. The patch only runs on the success path of perform_relocations (before `done:`, which early exits jump to). The same as MetalSharp.
2. The header page is made writable for sizeof(IMAGE_NT_HEADERS) and its old protection is restored. If NtProtectVirtualMemory fails, nothing is written.
3. A 32-bit image (IMAGE_NT_HEADERS32) is handled through the Magic check.
4. Interaction: our iOS unix-side relocation already writes ImageBase, so for those images this path isn't reached. It's only the PE-side relocation.
5. Off switch env.MADEIRA_RELOC_IMAGEBASE = 0 restores the exact old code path.
