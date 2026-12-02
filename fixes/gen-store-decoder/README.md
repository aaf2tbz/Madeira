# gen-store-decoder (rev=gen-store-1) - R-F1, target build 185
Branch: fix/gen-store-decoder (camhoc/Madeira, 1 commit on top of fix/build-0.2.184 @2f3f7a2). Off switch: env.MADEIRA_GEN_STORE = 0 (default ON; host tests pass).
Log lines: `[gen-store] rev=gen-store-1 on` (once, first store fault that no older emulator took) and `[gen-store] ... #N insn= kind= ea= size= wb=` (first 16).

## What
1. build/ntdll-unix/ios_store_decode.h: ONE pure-C decoder for AArch64 stores: STR/STRB/STRH + SIMD STR B/H/S/D/Q in uimm, STUR, pre, post, register-offset, STTR; STP/STNP W/X/S/D/Q (all modes); ST1 (1-4 regs), ST2/3/4 multiple structures, ST1-4 single lane, with imm/reg post-index. Not covered: STLR/STXR/CAS/atomics (other paths), STGP, SVE.
2. signal_arm64_ios.c: after every existing per-form emulator declines (and before `[store-undecoded]`), call the decoder, write through ios_alias_write, apply writeback. Existing emulators are untouched, so nothing that works today changes path.
3. FEX 0033 (stacks on 0032 = 184 step 05): the SMC decline (IosSmcSimdStoreDecline) also takes STUR B/H/S/D/Q, SIMD register-offset STR and ST1-ST4 (same switch).

## Tests (host, tests/store_decode/run.sh)
- 200,000 random words vs llvm-objdump: decoder accepts a word iff LLVM disassembles it as str/strb/strh/stur*/sttr*/stp/stnp/st1-4 (16,267 stores); only 3 differences, all SVE STR (excluded on purpose).
- 34 forms (incl. 0xAC814570 stp q16,q17,[x11],#32 and 0x6D0427E8 stp d8,d9,[sp,#64]): address, size, data bytes, writeback checked against hand-computed values: 0 fail.
- NOT done: iOS SDK compile of signal_arm64_ios.c and FEX Module.cpp (laptop compile check); 0033 hunk checked with `git apply --check` only against a stub of the post-0032 text, not the real FEX tree; no device run.

## What it does NOT claim
Whether the "Unhandled JIT SIGBUS ... 0xac814570" lines kill Planet Crafter / Cult of the Lamb / Silksong is UNPROVEN. In logs/planet-ppoff-182 NOswitch the process keeps running after 290 such lines (the log shows the retry landing: `[set-ctx] ... req pc=0x17d66f8f8`), and Cult of the Lamb's page says these lines are "Not a crash". The Zomboid JVM deaths in notes are CASAL / atomics (`Unhandled JIT SIGBUS CASAL 0x08ebfdc6`), not stores, so this patch does not touch them. This patch makes future store forms safe; it is not shown to be the Unity fix.
