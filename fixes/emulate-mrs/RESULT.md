# RESULT: emulate-mrs (laptop, 2026-12-02T00:16Z)
- Rule 14: grep CurrentEL / ID_AA64 / 0xd5384240 in the tree: wine/dlls/ntdll/unix/signal_arm64.c (Wine 11.22) has CurrentEL emulation; the iOS signal_arm64_ios.c (what the app builds) had none. MR 7009 page blocked; no git history for wine/ here.
- iOS clang syntax compile: 0 errors, same 1 warning as before. Host mock test: CurrentEL, ISAR0, PFR0 into x30, NZCV / MIDR not touched: ok.
- In fix/build-0.2.184 as step 18 (16 was taken by the Batman list). 02-18 apply on both 183 trees. Not device-tested.
