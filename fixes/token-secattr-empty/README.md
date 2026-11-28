# token-secattr-empty (Wine patch, off by default)

Written Nov 21 2026 by thread "Get Elderfield past its start screen". Patch paths relative to the wine folder (dlls/ntdll/unix/security.c), made against Nightly 0.2.76 source.
WRITTEN, host-compiled snippet only (gcc on stub types: off -> 2/NOT_IMPLEMENTED as before, on -> 0 with Version=1, count 0, 16 bytes, small buffer -> BUFFER_TOO_SMALL). NOT built in the real tree, NOT device-tested.

## Why (evidence)
Sentry GET-HELP-LOGS-1NS (Elderfield, 0.2.72, iPad19,1, 2026-11-21 22:50Z). Log order, same thread 0100:
`NtQueryInformationToken Unhandled token information class TokenSecurityAttributes` -> `[guest-log] sandbox\policy\sandbox.cc:71 Check failed: result == SBOX_ALL_OK.` -> `c000001d` trap -> `crashpad ... crash server did not respond, self-terminating` -> `status=0xffff7001` (60 s).
UNPROVEN: that the missing token class CAUSES the sandbox check to fail. Only the order is shown. The 60 s / 0xffff7001 ending is just crashpad's reaction (same ending BCD notes for Arctic Awakening).

## What it does
NtQueryInformationToken(TokenSecurityAttributes) returns an empty TOKEN_SECURITY_ATTRIBUTES_INFORMATION (Version 1, 0 attributes) when env.MADEIRA_TOKEN_SECATTR = 1. Logs `[token-secattr]` once.

## Switch
env.MADEIRA_TOKEN_SECATTR. Unset or 0 = old behaviour (ERR + STATUS_NOT_IMPLEMENTED), so no other game changes. Hand step (rule 8): add to Elderfield's OWN config:

    env.MADEIRA_TOKEN_SECATTR = 1

New switch name: regenerate the config catalog.

## Test
Elderfield on the build with the line above. Look for `[token-secattr]` and whether `sandbox.cc:71` still appears. If the FATAL still follows, the cause is elsewhere (next lead: BrokerServices Init, Wine bugs 53981/53983 family, already fixed in Wine 8.5/8.6, so check what else the sandbox broker queries) and this patch stays off.
Also confirm one other NW.js/Chromium game still starts without the line.

## Sources checked
BCD (ideas only): no Elderfield rule; nwjs-game-exe and winrt-wintypes-crashpad-exit rules show the same crashpad 60 s ending from other causes; no TokenSecurityAttributes or sandbox fix. Wine bugs 52845, 53981, 53983 (winehq lists). itch.io CrossCode NW.js thread (no help). No Elderfield report on ProtonDB-search snippets/forums found.
