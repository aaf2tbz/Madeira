# planet-crafter-stack-ovf (for 183; laptop, 2026-11-30T01:10Z)

rev `stack-ovf-sp-2`. One file: build/ntdll-unix/signal_arm64_ios.c (the ml612 [stack-ovf] block at bus_fatal). `patch -p1` at the source root, on 0.2.181. Off: **env.MADEIRA_STACK_OVF_SP_GATE = 0** (relabels as in 0.2.181). There is no static array: two static ints and one unsigned long counter. NOT device-tested.

## Problem (from the PC's report; I don't have the logs)
Planet Crafter, thread "Loading.PreloadManager": `[stack-ovf] ml612 ... EMULATOR STACK EXHAUSTED ... stack=[0x71f5550000..0x71f5590000] used=0KB ... reclassifying 80000002 -> c00000fd` x149. The fault is about 16 KB below that range. Mono raises StackOverflowException, the thread ends, and the screen goes black.

## Change
ml612 relabelled ANY bus_fatal fault within 16 KB below EmulatorStackLimit as STATUS_STACK_OVERFLOW, whatever the thread's sp. It now does so only when the fault is also at most 4 KB under the thread's sp (`fault < sp && sp - fault <= 0x1000`), which is what a push off the bottom is. Anything else keeps the code bus_fatal gave it, and logs
`[stack-ovf] stack-ovf-sp-2 #n NOT relabelled: fault=... is below the emulator stack [...] but not just below sp=...` (first 16, then every 1000th).
The original ml611/ml612 case (FEX's recursive deleter's own prologue push, fault = sp - 0x20) is still relabelled.

## Retest
Planet Crafter, same config. Look for `stack-ovf-sp-2 ... NOT relabelled` instead of `reclassifying ... c00000fd`, and see whether PreloadManager survives (Mono may still fail on the access violation; then the next step is finding the stray pointer).
