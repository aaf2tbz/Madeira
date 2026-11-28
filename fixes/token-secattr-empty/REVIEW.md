# Review: token-secattr-empty

Verdict: OK with nits (do not merge before the first item is fixed). Not built or run by me; read only.

**Files touched:** only dlls/ntdll/unix/security.c, inside NtQueryInformationToken's switch. The README is the only other file.

**Who reaches class 39:** any caller that queries TokenSecurityAttributes. That is mainly Chromium, NW.js, Electron and CEF sandbox code, and possibly WebView2 or AppContainer checks. With the switch unset, they get exactly what they get today.

**Switch off:** the getenv returns NULL or "0", the block is skipped, and control falls to the existing default ERR and STATUS_NOT_IMPLEMENTED. This matches the old behaviour. The only extra cost is one getenv, and only on class 39. Non-numeric values give atoi 0, which is also off.

**C review:**
- Struct layout: Version and Reserved are USHORT, AttributeCount is ULONG, then a pointer. That is 16 bytes on LP64 and 12 on 32-bit, matching Windows TOKEN_SECURITY_ATTRIBUTES_INFORMATION. Using sizeof is fine.
- Fallthrough: the "/* fall through */" comment sits right before default, so it should not warn. Declarations come before statements.
- Nit: the hunk's context line is a literal " x". It will not apply to the real tree, so regenerate the patch with git diff.
- Possible bug, unconfirmed: I think upstream sets `*retlen = len` after the switch, with len starting at 0. If so, `break` overwrites the retlen set here with 0. Check the real function. Setting len = sizeof(*sa) fits the existing pattern better than writing retlen directly.
- Nit: ERR for an informational one-time message is noisy. Use FIXME or WARN, or keep it, since ERR is easy to find in the logs.

**Real Windows:** I did not check online and am unsure. I believe a token with no attributes returns success with Version 1 and AttributeCount 0, but I could not confirm it.

**Still unproven:** the README says it is unproven that this class causes the sandbox.cc:71 failure.

## Author follow-up (Nov 21)
- Nit 1 fixed: context line " x" came from my mock file; replaced with the real line `        }` (the closing brace of the TokenLinkedToken request block). Re-check with `patch --dry-run` on the build tree.
- Nit 2 checked: in the 0.2.76 source NtQueryInformationToken goes from the switch straight to `return status;` (no later write to *retlen), and `*retlen = len` earlier is 0 for class 39, so setting 16 inside the case holds.
- Still unconfirmed: what real Windows returns for a token with no attributes (empty struct vs STATUS_NOT_FOUND).
