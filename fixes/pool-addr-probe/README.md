# pool-addr-probe: can the debugger prepare memory at an address WE hold? (R-J2, Dec 2)

TEST ONLY, LOG ONLY, default OFF. Never part of the shipped fix: if it passes, the real change is a separate patch.

Online (Dec 2): StikJIT INTEGRATION.md (github.com/StikDebug/StikJIT): `JIT26PrepareRegion(address,length)` "if the JIT engine creates the mapping itself, pass its address and size instead" -- so a caller-chosen address is a documented use. Husk docs/02-jit-substrate.md (Leviidev/Husk, source reading, not device-verified): `_M<size>,rx` allocates in the debugged process; `prepare_memory_region` then only writes 1 byte (0x69) into every 16 KB page via gdb `M`. StikJIT PR #5 (write full addresses when preparing JIT pages) read by title only. No PR/issue found about placing the pool at a caller-chosen address; nothing found that says plain (non-debugger) memory is refused. Not checked: StikDebug repo issues (search returned none), Muffin-EMU PR #89 (title only). Unproven whether TXM accepts exec on pages the debugger did not allocate.

## What it does (patch vs source/madeira-0.2.181, `patch -p1 --dry-run` clean; probe block gcc -fsyntax-only with stubs OK; Swift not typechecked, not built for iOS)
Switch: `pool-addr-probe = 1` or `2` in the game's own cfg (or madeira.cfg). Runs in StikJITHelper.detachDebugger() just before jit26_detach (debugger still attached), on its own 1 MB regions; never touches the real pool. Each step is appended and fsynced to Documents/pool-addr-probe.log (and the normal log as `[pool-addr-probe]`) BEFORE it runs, so a kill shows the last step reached.
- mode 1 PLAIN: vm_allocate RW region P, `prepare(P)`, write `mov x0,#42; ret` at +0x200, vm_protect RX (then RWX if refused), run it. Answers: does TXM allow exec on memory the debugger did not allocate?
- mode 2 REMAP: debugger allocates RX region X; vm_remap X onto our own placeholder Y (FIXED|OVERWRITE); run at X (control), run at Y, free X, run at Y again. Answers: can the pool live at an address we choose while the debugger's own address is given back? That would also let us accept a pool the debugger put in the guest window / low area by remapping it.
Reading the result (quote the line): `RESULT ...: 42 (EXECUTED OK)` = works; `-1000-N` = faulted with signal N; `prepare returned (nil)` = refused; a log that ends before `RESULT` = the app was killed at that step.

## If it passes
Mode 1 pass: pool-first/pool-b-hold collapse to "hold one run at the constructor, prepare it at that address". Mode 2 pass only: remap route, needs a debugger region that fits (still first-fit) but frees us from the placeholder-above-stack problem. Both fail: the lottery stays; R-J1 arbiter (hold more) is the only path; close this lead.

## Retest / pass bar for the real change (later)
pool >= 840 MB and 0 EXHAUSTED over 3+ launches of Halo and BO3. This patch itself is a yes/no experiment, 1 launch per mode is enough.
Rule 16 group: jit-pool-full-183 (Halo, Cyberpunk, BO3) + pool-b-hold, pool-first (same problem).
- Retest list add: State of Decay 2 (iPhone, needs Cameron); pass = title screen, 0 EXHAUSTED, no CEF crash.
- Dec 2 CORRECTION (relayed): SoD2 crash persists with pool-split 864 MB and 0 EXHAUSTED (libcef.dll+0x2212d4f read 0x4C0), so NOT a pool-size problem; keep on the retest list only as a check.
