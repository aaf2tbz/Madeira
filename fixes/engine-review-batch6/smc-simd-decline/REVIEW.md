# Second review: smc-simd-decline
- Check the three masks in IosSmcSimdStoreDecline against the ARM ARM (LDR/STR SIMD&FP immediate: unsigned offset, unscaled and pre/post). Bit 22 (opc<0>) = 0 means a store. The STUR mask includes bit 23 = 1, which is Q only.
- Confirm that the result equals FEXCore's decline. HandleUnalignedAccess returns nullopt, the SMC branch then claims the fault (returns true) and Pc stays unchanged. Here the helper returns true and Pc is unchanged. The only differences are that no "Unhandled JIT SIGBUS" line is printed and no backpatch lock is taken.
- NtQueryVirtualMemory runs only on logged hits (first 16, then every 100,000th), the same call the existing [sigbus-diag] makes in this handler.
- Format strings: the placeholder count was checked against the argument count for all three edited EFmt calls (33/33, 4/4, 10/10).
- Risk: low. It changes no outcome. Compile check on the laptop.
