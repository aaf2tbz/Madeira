# emulate-mrs (185 step 18; Zomboid native Java)
The ARM64 java.exe (aarch64 session) stops on `mrs x16, CurrentEL`, then `mrs ID_AA64ISAR0_EL1`: EL0 may not read these on iOS.
Fix in build/ntdll-unix/signal_arm64_ios.c: ios_emulate_mrs(), called from the Mach EXC_BAD_INSTRUCTION path and from ill_handler.
CurrentEL -> 0; the ID register block (op0=3 op1=0 CRn=0 CRm=1..7) -> ID_AA64ISAR0/ISAR1/PFR0 from hw.optional.arm.FEAT_* sysctls, others 0. pc += 4.
Credit: based on Wine's ill_handler CurrentEL emulation (dlls/ntdll/unix/signal_arm64.c, Wine 11.22), which the task names as Wine MR 7009 by Billy Laws (LGPL-2.1-or-later, like the rest of Wine; THIRD-PARTY-NOTICES already covers Wine). The MR page could not be read from the laptop (WineHQ GitLab bot filter), so the MR number and author are as given in the task, not checked.
Off: env.MADEIRA_EMULATE_MRS = 0. Rebuild: ntdll-unix.
