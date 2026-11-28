# REVIEW segv-loop-addr

## Self-review
- Read: segv_handler guard block (0.2.180 :13733-13848), ios_fgr_bsd_slot / slot_get (:284-300), segv-loop-thread switch (:302-322), ios_guest_deliv_seq / ios_fault_slot / ios_note_guest_delivery (:3159-3169), setup_raise_exception (:9846-9853), Mach-path ml876 breaker (:7170-7215).
- The run test changes from `this_pc == *lastp` to `this_pc == *lastp && !fault_restart`. A restart takes the existing else branch (`*lastp = this_pc; *cntp = 1; t0`). It does not zero `*lastp`, so a pc-0 fault also restarts correctly.
- The struct gains `addr` and `seq`, and slot_get resets them. The statics path gets matching statics.
- `pthread_mach_thread_np(pthread_self())` + `ios_fault_slot` is the same key setup_raise_exception uses for the bump. ios_guest_deliv_seq has 16 slots, so another thread hashed to the same slot can cause an extra restart. That only makes the guard fire later, never earlier. This is the same trade-off the Mach path accepts.
- The switch parses "0" explicitly (e[0]=='0' && !e[1]), uses the same atomic lazy pattern as ios_fault_guard_rate_on, and is cached.
- Applies cleanly: yes. `patch -p1 --dry-run` on a pristine copy is clean. On top of bo3-stp-sd-emul it is clean too (offset 23, no fuzz).
- Host check: I extracted the patched guard block, the slot table, the switch helpers and the deliv-seq helpers from the patched file into a harness with stubs (PC_sig/REGn_sig/ERR/x18 fixup/pthread_mach_thread_np). It compiles with gcc -std=gnu11 -Wall -Wextra and no warnings in the patched code. It ran these cases:
  same pc+addr, no delivery: FATAL at 5 (unchanged); same pc, new addr each time x8: no FATAL; same pc+addr with a delivery between x8: no FATAL. The same three cases pass with MADEIRA_FAULT_GUARD_RATE=1 and with MADEIRA_SEGV_LOOP_SAME_THREAD=0. With MADEIRA_SEGV_LOOP_ADDR=0 all three are FATAL (the old behaviour, restored).
  NOT checked: the whole signal_arm64_ios.c was not compiled (no iOS SDK). Nothing was tested on a device.

Laptop compile: pending
Second review: pending
