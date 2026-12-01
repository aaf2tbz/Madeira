# RESULT: gta-chacha20 (laptop, Dec 1)
**Compile: PASS.** Host syntax compile with the GnuTLS 3.8.13 headers: 0 errors / 0 warnings, before and after. Not built for iOS.
**Review: PASS WITH NOTES.** Details in README.md: the patch is a global TLS change, it is off with MADEIRA_GNUTLS_CHACHA20=1, and the cause is likely but not proven. Not device-tested.
