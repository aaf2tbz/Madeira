# Self-review
- Read gen_gnutls_symtab.sh in full (lines 1-80 relevant) and ios_gnutls_shim.h:1-12 (pristine).
- Applies cleanly: yes on pristine and on all3 (neither file touched by earlier patches).
- Host check: `bash -n` OK. Ran the patched script in a temp tree (scratchpad temp, removed) with copies of wine/dlls/secur32/schannel_gnutls.c and wine/dlls/crypt32/unixlib.c and an empty libgnutls.a: rc 0, wanted-name list printed, table written. With crypt32/unixlib.c removed: "ERROR: gnutls symtab source missing: ..." and rc 1. GNU nm on Linux is not the Mac nm, so the table contents were not compared against the shipped gnutls_symtab_ios.c.
- Comment-only change in ios_gnutls_shim.h (it is -include'd, so it causes a recompile of those unixlibs).

Laptop compile: pending

Second review: pending
