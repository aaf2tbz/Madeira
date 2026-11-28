# bo3-getctx-dr-log (rev=getctx-dr-log-1), LOG ONLY
File: wine/dlls/ntdll/signal_arm64ec.c (PE ntdll, arm64ec build). Full file + patch vs 0.2.180.
Off: env.MADEIRA_GETCTX_DR_LOG = 0 (default on; it is inside the existing ml715 cap of 48 lines, so 48 lines at most).
Why: BO3's own threads call NtGetContextThread on themselves with flags 0x0010001b (includes CONTEXT_DEBUG_REGISTERS)
(0.2.180 log: `[ec-getctx] ml715 #1 handle=FFFFFFFFFFFFFFFE ... flags=0010001b`). A classic Arxan anti-debug check is
"Dr0-Dr3 nonzero = hardware breakpoint = debugger". Two fork/port leads (playport 0255/0258, TimmyTurner51 bf3ca0f1e)
say Dr registers came back as stack leftovers in ARM64EC contexts. Ours fills self-gets from FEX ([dr-pass]), so it
is PROBABLY zero, but nothing logs the values. This line prints what the caller receives.
Line: `[getctx-dr-log] rev=getctx-dr-log-1 #N self=1 dr0=... dr7=...`. Pass = line present; anything nonzero = lead.
Not compiled (laptop compile + review).
