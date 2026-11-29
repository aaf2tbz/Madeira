# RESULT: bo3-getctx-dr-log

Checked on the Linux laptop against 0.2.180-og.

## Compile
The patch (its header names /mnt/... paths: apply with `patch wine/dlls/ntdll/signal_arm64ec.c < bo3-getctx-dr-log.patch`) applies to 0.2.180, and the result equals the full signal_arm64ec.c in this folder. halo-mcc-exit-ring and outputdebugstring-wide-order are already in 0.2.180, so there is nothing to collide with (their code is in the base it applies to). Not compiled (Wine is not configured on the laptop). ios_dr_is_self, CONTEXT_AMD64_DEBUG_REGISTERS and the Dr0-Dr7 fields exist (NtGetContextThread takes the x64 CONTEXT on ARM64EC).

## Review: PASS
- Log only, inside the existing ml715 block (capped at 48 calls, shared with that log), only for a successful call that asked for debug registers. Off: MADEIRA_GETCTX_DR_LOG = 0 (read once; a longer value counts as on).


## Wine PE compile (2026-11-29T04:36Z, laptop)
Syntax-only compile with llvm-mingw clang (Wine's own headers, widl-generated COM headers; script ~/madeira-laptop-tools/pe.sh), each file before and after the patch on 0.2.180-og.
IN: applies; dlls/ntdll/signal_arm64ec.c compiles on arm64ec, no errors, no new warnings (18 before, 18 after).
