# bo3-int2d-log (rev int2d-log-1) — LOG ONLY, no behavior change
Logs the first 24 (then every 2000th) STATUS_BREAKPOINT exceptions in wine/dlls/ntdll/signal_arm64ec.c: ExceptionAddress, Rip, their difference, Rax, NumberParameters, ExceptionInformation[0], 6 bytes at Rip-5, tid.
Why: BO3's Arxan checker uses `int 0x2d`. Our 181 log: ExceptionAddress 0x15BBDF1D7, Rip 0x15BBDF1D6 for `cd 2d` at 0x15bbdf1d4. Wine's test_debug_service expects Rip = int addr+2, NumberParameters=1, Info[0]=Rax. Whether our values differ from Windows is UNPROVEN; this log measures it.
Off switch: env.MADEIRA_INT2D_LOG = 0. Default on only when build includes it (log only).
Check: host compile of probe with stubs OK (prints expected line). Not iOS-SDK built.
Apply: patch against 0.2.180/181 signal_arm64ec.c. Needs laptop compile + second review. Build 183+ (184 on hold).
Same-fix group: anti-tamper-self-quit (OW2 also traps); log only, so no retest of other games beyond normal sweep.
Send back: [int2d-log] lines from BO3 session log.
