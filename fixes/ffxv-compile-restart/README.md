# ffxv-compile-restart (NOT A PATCH YET: research note, Nov 28)

Online: GameNative/FEX branch `gamenative`, patch 0001 (Dmage22, d2r/clean, MIT, "restarts the compiler at inaccessible pages instead of deadlocking"; also FEX-Emu/FEX#5328 analysis). Also read: FEX-2501/2508 notes (inline SMC for Denuvo "may" work), Wine MR10985 (not related), PCGamingWiki (Steam FFXV uses Denuvo). No FFXV fix found anywhere.

Log (FFXV 0.2.101, iPhone, 168 s, exit 1): ends with
`[fault-stuck] BREAKING LOOP: page 0x6fc6f84000 pc 0x106da2a98 repeated 50 times` after
`[av-detail] #13 p0=READ p1=0x6fc6f84db4 hostpc=0x106da2a98 ... region=0x1000000000+0x6000000000`.
A native READ of an unmapped host address, not the denuvo64.dll writes (those show "store landed", "Handled inline self-modifying code #3").
CAUSE: UNPROVEN. Hypothesis: FEX frontend/compiler reads guest bytes from an inaccessible page (patch 0001 case).

0.2.180 FEX tree (source/madeira-0.2.180/Madeira/FEX): has NO CompileRestartJump/CompileDepth (grep, Core.cpp has only IosAdjustUnpublishedCompileDepth).
`patch -p1 --dry-run` of GN 0001 on our tree: 5 of ~29 hunks fail (Core.cpp 1, Module.cpp 3, Exception.h 1, InvalidationTracker.cpp 1). Needs a hand merge, and a build + device retest.
Overlaps pending-prs/stale-noexec (same Module.cpp area; its REVIEW says FIX FIRST).
Off switch needed (env.MADEIRA_COMPILE_RESTART = 0), REVIEW.md, second review. Not done.

## UPDATE Nov 28 (port started, then stopped)
Hand merge of GN 0001 on top of stale-noexec worked for Core.cpp, InternalThreadState.h, Frontend.cpp and the Module.cpp call site (RestartCompileOnFault + QueryGuestExecutableRange still to write by hand); 4 Module.cpp hunks, Exception.h, InvalidationTracker hunk 2, OpcodeDispatcher hunk 1 rejected.
Stopped because relevance looks WRONG: the stuck read's host pc 0x106da2a98 lies in the app image range (launch line: address-map=[0x104d8c000,...), i.e. native unix-side code, not in the JIT pool where FEX (xtajit64) runs (pool pcs are 0x17b9.../0x17e7...). GN 0001's restart is caught by FEX's ARM64EC exception handler (Module.cpp), which a native-pc fault never reaches (signal_arm64_ios.c comment at the breaker: "Native unix-code faults (dylib pc) can never be delivered to guest SEH"). So it would not catch this fault. UNPROVEN either way; next step is to find what code is at 0x106da2a98 (symbolicate from the build's dSYM / map) before any patch.
