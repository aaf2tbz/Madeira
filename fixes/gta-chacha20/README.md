# gta-chacha20

## Why
GTA V Enhanced: Epic (EOS) login fails. The server picks the ChaCha20-Poly1305
cipher (gnutls cipher 23). Wine's schannel has no Windows name for it:
`get_cipher_algid`, `get_mac_algid`, `get_cipher_len` and friends log a FIXME and
report 0 / `<unknown>`. Windows has no CALG value for ChaCha20, so there is no
correct number to add there.

## What
`wine/dlls/secur32/schannel_gnutls.c`, `set_priority()`: add
`:-CHACHA20-POLY1305` to the GnuTLS priority string, so we never offer
ChaCha20. Servers then pick AES-GCM, which schannel already maps fully.
The priority buffer goes from 128 to 256 bytes so the longer string fits.

## Off switch
Set `MADEIRA_GNUTLS_CHACHA20=1` to keep offering ChaCha20 (old behaviour).
Default (unset) drops it. If `GNUTLS_SYSTEM_PRIORITY_FILE` is set to a real
file, Wine uses that file instead and this change does nothing (as before).

## Files
- `gta-chacha20.patch` - apply with `patch -p1` from the Madeira tree root.
- `tree/` - edited file. `orig/` - unchanged copy.

## Rebuild needed
Yes. This is the unix side of secur32, built into `libntdll_unix.a` by
`build/ntdll-unix/build.sh` (`secur32_unixlib`). Rebuild that and the app.

## Checks done
- `patch -p1 --dry-run --fuzz=0` applies cleanly to b181/t184ppb.
- `cc -fsyntax-only -Wall` (host gcc, x86_64) with GnuTLS 3.8.13 headers from
  the same tarball the iOS build uses: before 0 errors / 0 warnings, after 0 / 0.
- Not built for iOS. Not tested on a device. Not tested with GTA V.

## Review (laptop, Dec 1)
Written by a laptop helper. Reviewed by the laptop (read in full): the string only gets `:-CHACHA20-POLY1305` appended after the protocol flags; worst case about 142 bytes, so 256 is enough; the GNUTLS_SYSTEM_PRIORITY_FILE early return is unchanged; client and server credentials both drop it. **PASS WITH NOTES**:
- The text "gnutls cipher 23" is not in our tree, so it probably comes from the EOS/game side, or from a log the thread has. What our schannel actually does with cipher 23 is FIXME "unknown algorithm" and 0 / `<unknown>` in the connection info (QueryContextAttributes). That this is what fails the login is likely but not proven.
- Default ON means every TLS client in every game stops offering ChaCha20. That is safe for normal servers, which all take AES-GCM, but it is a global change. Set MADEIRA_GNUTLS_CHACHA20=1 if anything regresses.
- Test: GTA V Enhanced EOS login, plus one other online game (Steam login in Dock, one EOS game).
