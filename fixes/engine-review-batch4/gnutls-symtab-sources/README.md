# gnutls-symtab-sources (engine review E366, also E339; marker ml-erE366)

What: build/crypto-unix/gen_gnutls_symtab.sh still lists wine/dlls/bcrypt/gnutls.c, which Wine 11.22 removed. grep prints "No such file" on every ntdll-unix build and the run carries on, because set -e does not see an error inside a pipeline. Drop the stale path and stop the script when any listed source is missing, so a real missing file can no longer shrink the symbol table without notice. Fix the stale "bcrypt" in the shim header comment.

Why:
- gen_gnutls_symtab.sh:13 `set -e`, :42-46 SOURCES with `"$WINE_SRC/dlls/bcrypt/gnutls.c"` at :43; :51 and :53 grep all SOURCES inside `{ ... } | sort -u`.
- build/ntdll-unix/build.sh:115 `"$CRYPTO_DIR/gen_gnutls_symtab.sh" > /dev/null` (stderr shown).
- wine/dlls/bcrypt now has only Makefile.in, bcrypt.spec, bcrypt_main.c (review check, E366). Shipped 0.2.180 bcrypt.dll in all three farms is the SymCrypt build (strings "v103.11.0__2026-03-28..._748c20f1fc48", imports advapi32/ucrtbase/kernel32/ntdll only; checked with llvm-objdump in scratchpad/ipa180), so bcrypt needs no GnuTLS names.
- build/crypto-unix/ios_gnutls_shim.h:2 still names bcrypt.

Games: none at run time. Build safety: the generated table is the same as today (bcrypt's file was already missing).

Off switch: none (build script only).

Online: https://github.com/wine-mirror/wine/commit/50c4a503b ("bcrypt: Get rid of the unixlib", from the review's online note for E070).

Test: ntdll-unix build log shows no "dlls/bcrypt/gnutls.c: No such file" line; regenerated build/crypto-unix/gnutls_symtab_ios.c is unchanged against the current one (git diff empty).

Needs rebuild of: nothing by itself (next ntdll-unix build runs it).
