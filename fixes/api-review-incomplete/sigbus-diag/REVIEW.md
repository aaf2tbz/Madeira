# REVIEW sigbus-diag
Files touched: FEX/Source/Windows/ARM64EC/Module.cpp (HandleUnalignedAccess wrapper + one init block next to smc-store-fastpath); build/ntdll-unix/signal_arm64_ios.c (else-branch of the Q-pair store emulator, ~line 5539). Log only.
Could break: (a) the FEX log calls NtQueryVirtualMemory and reads instruction words inside an exception handler: reads happen only when IsJIT (code buffer) and only within the pc's 4 KB page; ea memory is never dereferenced. (b) ntdll else-branch runs only when the existing condition already failed (store would have fallen through before); it calls getenv once, in the Mach handler, then dprintf. (c) log volume capped 32/16 lines (+every 1000th for FEX).
Off: env.MADEIRA_SIGBUS_DIAG = 0. Second review Nov 25 (fresh agent): BLOCK until one compile error was fixed (a raw newline inside the ntdll format string, from my script's escaping), then OK. FIXED: the patch now has the escape on one line, and the real block, extracted from the patched file, compiles. Suggested change DONE: separate counters and a sigbus/smc tag in the FEX log. Reviewer confirmed: Pc unchanged on decline, X[0..30]/Sp valid, same-page reads only when IsJIT, no new locks, successful paths unchanged, MADEIRA_SIGBUS_DIAG=0 turns both off. Format placeholders re-checked with std::format at compile time. Not device-tested; not built with the iOS toolchain.

## Second review (Claude API, Nov 28 2026)
Independent pass by claude-opus-5-5 (adaptive thinking) from the patch, README/REVIEW and excerpts of the 0.2.180 source. It had no compiler and no device, so 'unproven' means not shown by the text it saw. Its source excerpts were incomplete for Wine/FEX/build files, so 'applies' claims are replaced by the real `patch --dry-run` result below.
Apply check (patch --dry-run on merged 0.2.180 tree): 0025-fexcore-sigbus-diag.patch: FAIL:  can't find file to patch at input line 3; ntdll-sigbus-diag.patch: FAIL: already applied/reversed 
Verdict: INCOMPLETE (model ran out of output tokens; partial text below, unverified).
```json
{
  "verdict": "FIX_FIRST",
  "applies_to_0_2_180": "unproven",
  "off_switch": "present",
  "blockers": [
    {
      "what": "The patch was written and dry-run against 0.2.101 for the 0.2.102 build. There is no evidence for 0.2.180: both excerpts are missing. It may already have shipped in 0.2.102, which would make it a duplicate. If it did not ship, the hunk offsets (e.g. @@ -5554 in signal_arm64_ios.c, @@ -2272 in Module.cpp) are 78 builds stale.",
      "evidence": "README: \"# sigbus-diag (Requiem thread, Nov 25 2026) — LOG ONLY, no behaviour change. For 0.2.102.\" / \"both patches `patch --dry-run` clean on 0.2.101 source\" / excerpts: \"Source/Windows/ARM64EC/Module.cpp: NOT FOUND in 0.2.180 source\"",
      "fix": "On the laptop, grep the 0.2.180 tree (FEX/ and build/ntdll-unix/) for \"[sigbus-diag] rev=sigbus-diag-1\". If found, mark the folder already_present and drop it. If not found, rebase both files on 0.2.180, re-run the dry-run and record it. Also check that the file number 0025 is still free in build/fex-patches/."
    },
    {
      "what": "Neither patch file is safe to apply alone. The ntdll else-branch hangs off the Q-pair store emulator, and the FEX hunk edits the SMC-path HandleUnalignedAccess call. Other queued patches edit both of these areas, so the context lines, and the variables the log uses, may change.",
      "evidence": "\"Added 07:10Z: oversize-reserve-min-mb (... touches signal_arm64_ios.c like bo3-stp-sd-emul: collision check queued\" / \"fh6-smc-block (FEX Core.cpp + ARM64EC Module.cpp ... Module.cpp collision check)\" / patch: \"} else if (Exception::HandleUnalignedAccess(CPUArea, *NativeContext, CTX->IsAddressInCodeBuffer(Thread, SmcPc), true)) {\"",
      "fix": "Apply sigbus-diag in the apply-all run together with bo3-stp-sd-emul, oversize-reserve-min-mb, fh6-keep-jit-regs, fh6-smc-block, halo-mcc-exit-ring and l1-null-guard. Fix the order and confirm that every identifier the log uses still exists in the final emulator block: fault_addr, effective, values, insn, fault_pc, mode, rn, base_old, off, alias_fault, honor_guest_prot."
    },
    {
      "what": "The new env key has no config catalog entry. The queue requires catalog entries for MADEIRA_* switches.",
      "evidence": "Patch only reads: \"const char* SigbusDiagOpt = getenv(\\\"M
