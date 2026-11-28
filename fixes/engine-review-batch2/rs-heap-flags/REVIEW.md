# REVIEW: rs-heap-flags

## Self-review
- Files: madeira-d3d12/src/pe/madeira_d3d12.c, src/unix/madeira_ir_unix.mm, src/unix/madeira_dxil_cache.h, src/madeira_ir_abi.h (comment only).
- ABI layout is unchanged. The field already existed (abi.h:169), and the PE side already copies it (F:17354) and hashes it (F:17020).
- The flags word is read with its own `bad_f`. A blob shorter than 24 bytes is not refused (the old header checks are unchanged) and just gets flags 0.
- The single root-signature creation path is F:15724 (the only `&g_rootsig_vtbl` assignment). mad_rootsig gets the new `root_flags` field, and calloc zeroes it.
- gotos: `goto truncated` is only reached after `rsflags` is declared and set, and no goto jumps over its initialisation into use.
- Cache keys: the unix key (madeira_dxil_cache.h) adds the bits only when they are non-zero. The PE key already hashed them. So existing entries are kept, and blobs with flags get new keys. MAD_DXC_VERSION was not bumped on purpose: no old entry was ever made with flags.
- Applies cleanly: yes, on pristine (dry run) and together with lazy-fail-log, dev-worker-leak, child-devref, diag-quiet-defaults, d3d12-dual-source-mrt and d3d12-residency-noop (offsets only).
- Host checks:
  - madeira-d3d12/tests/native/dxil_cache_test.c, built with clang against the patched header and run: `117 passed, 0 failed`.
  - The unix flags expression was compiled with clang -Wall against the bundled ir_root_signature_flags.h (scratchpad/hc2/msc.c).
  - The PE flags-read block was compiled and run in a stub harness (scratchpad/hc2/rs_snip.c): bytes 0x0c00 at offset 20 give 0xC00.
  - Not done: the full PE file and madeira_ir_unix.mm were not compiled (no mingw / Apple SDK here), and nothing was run on a device.
- Risk: medium. MSC may now convert shaders differently when it sees these flags. It only affects root signatures that set them.

## Laptop compile: pending

## Second review: pending
