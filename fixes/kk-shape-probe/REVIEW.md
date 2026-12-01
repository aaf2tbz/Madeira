# REVIEW: kk-shape-probe
- Own code, MIT, public Apple/Mach APIs only. Off by default (env.MADEIRA_KK_SHAPE_PROBE = 1 to turn on; unset = only one cached getenv).
- Not compiled. Second review done (Dec 1, read-only): clean. Applied its minor findings: table 8192 -> 65536 slots, CPU baselines seeded on the first call, host_statistics failure no longer wraps the delta. Left: mach_host_self() port reference per 10 s (negligible); memory-management mode (MRC) inferred from the file's use of autorelease, not from build flags.
