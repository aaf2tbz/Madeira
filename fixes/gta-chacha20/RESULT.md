# RESULT: gta-chacha20 (laptop, Dec 1)
**Compile: PASS.** Host syntax compile with the GnuTLS 3.8.13 headers: 0 errors / 0 warnings, before and after. Not built for iOS.
**Review: PASS WITH NOTES.** Details in README.md: the patch is a global TLS change, it is off with MADEIRA_GNUTLS_CHACHA20=1, and the cause is likely but not proven. Not device-tested.

## 2026-12-01T22:26Z in 184 as step 13 (opt-in)
Default OFF as asked: the switch is now env.MADEIRA_GNUTLS_NO_CHACHA20 = 1 (exactly 1) in the game's config; unset = ChaCha20 offered as before. Host syntax compile 0/0 before and after. Applies --fuzz=0 on 183 + 02-12. Catalog entry added.
