in-already

# RESULT: token-secattr-empty

Checked on the Linux laptop against 0.2.180-og.

## Compile
`patch -p1 --dry-run` in wine/: "Reversed (or previously applied) patch detected": the change is already in 0.2.180 (wine/dlls/ntdll/unix/security.c has MADEIRA_TOKEN_SECATTR 3 times; Madeira builds that file from the wine tree, there is no security_ios.c). DROP the branch's patch; the switch already exists.

## Review: PASS (already shipped, off by default)
Empty TokenSecurityAttributes (Version 1, 0 attributes) only with MADEIRA_TOKEN_SECATTR set to a non-zero number; BUFFER_TOO_SMALL with the needed length; logs once.
