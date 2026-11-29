# RESULT: wine-reloc-imagebase (laptop, 2026-11-29T22:26Z; second review, independent)

## Apply: PASS. patch -p1 in wine/ at fuzz 0, on 0.2.181 (the laptop's 181 tree; not queue/wine-1204, which I don't have).
## Compile: PASS. wine/dlls/ntdll/loader.c with llvm-mingw for x86_64, arm64ec, i686 and aarch64: OK, with the same warning counts as before (1/2/1/1).

## Review: PASS WITH NOTES
1. It matches what the unix side already does (wine/dlls/ntdll/unix/virtual.c:2993 and virtual_ios.c:29020/29095 write ImageBase = map_addr).
   - The only PE reader is perform_relocations' own `module == base` early return, so a second call becomes a no-op, which is safer.
   - virtual_relocate_module gets delta 0. Unwind uses DllBase.
2. The header page is made PAGE_READWRITE with NtProtectVirtualMemory, written only if that worked, and then the old protection is restored. It runs only on the success path.
3. 32/64-bit is chosen by Magic. For a 32-bit image the protect size is sizeof the 64-bit header (16 bytes too big, harmless). i386 ntdll compiles (above).
4. The JIT pool copy is made at map time, before this write, so pool relocation is unchanged. The child copy uses the stored pe_image_base.
   - **Unproven:** the restore NtProtectVirtualMemory fires the iOS NtProtect-sync (virtual_ios.c:39705+). That copies the header page into the pool copy, and its pointer-translation loop may rewrite the new ImageBase there to the pool address. Readers through the module handle see the right value. Low risk.
5. Switch: RtlQueryEnvironmentVariable_U, the same as heap.c. Only "0" turns it off, and off is exactly the old code. A child started with a custom environment block won't see the switch.
6. Minor: an image with relocs->Size == 0 that was mapped away from its base keeps a stale ImageBase. MetalSharp does the same.
