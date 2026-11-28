# RESULT: raft-tls-probe-clear-dprintf

Checked on the Linux laptop against 0.2.180-og.

## Compile: N/A (no patch file on the branch: README describes the one-line change)
The base is in 0.2.180: the ml-tls-probe block, ERR( "[tls-probe] clear index=..." ) at build/ntdll-unix/virtual_ios.c:31283. Replacing `ERR(` with `dprintf( 2,` keeps the same format string (already ends in \n) and arguments: compiles the same as the [kusd-fill] dprintf at :31537. Not compiled.

## Review: PASS WITH NOTE
- Note: the probe is ON by default (ios_tls_probe_on, off only with MADEIRA_TLS_PROBE=0) and logs up to 256 lines per process. While it was ERR on the quiet `virtual` channel those lines never showed; with dprintf every game's log gets them (one per TlsFree with this-process threads). Fine for the Raft row; consider default-off afterwards.
- Nobody wrote the patch file: the build thread should make it (or I can, if asked).
