# REVIEW: xprobe-pe-block-checked

## Self-review
- Files:
  - `build/ntdll-unix/server_ios.c`, 5 hunks: forward declaration :409, storm-end call :442, new functions after :2027, xprobe copy :3544, process_exit_wrapper call :6497;
  - `dxmt/src/winemetal/unix/winemetal_unix.c`, op 5, :8350.
- Applies cleanly: **yes**.
  - `patch -p1 --dry-run` passed on pristine 0.2.180.
  - It also passes after applying batch 1 `slot-reuse.patch` (offsets only, no fuzz).
  - It also passes after slot-reuse plus out2 `diag-log-limits.patch` (its server_ios.c hunks; offsets only).
- Clash: slot-reuse touches the same two exit functions, at storm-end :445-450 and process_exit_wrapper :6469. My calls are placed earlier in each function (after the "[redeliv] ending" log, and right after `dead_peb` is read), so the hunks stay apart. No other pending-prs or out2 patch touches winemetal_unix.c.
- The madeira-bcd fps-gov block (:3557-3569) and `ios_fps_cap_dxmt_pace` (:3104-3118) are not edited. They see the cleared global.
- `ios_jit_current_peb` is already declared in server_ios.c (:197). The exit paths' PEB comes from `ios_proc_sockets[i].peb`, found via the same `ios_jit_current_peb()` (:200-207), so the identities match.
- Host check: a harness at `host-test/` (see RUN.txt). The new functions and the xprobe read are cut verbatim from the patched file and compiled with stubs. `ios_ts_read` is stubbed with `process_vm_readv`, which fails on unmapped memory as vm_read_overwrite does. It checks:
  - publish, then a read;
  - a non-owner exit keeps the block;
  - the owner's exit drops the block and the roles;
  - an unmapped block is dropped by the checked read;
  - with `MADEIRA_XP_PE_SAFE=0`: the old memcpy, and nothing is forgotten.
- Harness results: gcc ASan+UBSan and clang -O2 both report ALL PASS, for the default, =0 and =1.
- Not checked:
  - The real files do not compile here: `clang -fsyntax-only` on server_ios.c stops at a missing `config.h`, and it needs the Wine build tree and Darwin headers. winemetal_unix.c is Objective-C against Metal.
  - No iOS build, no runtime behaviour, and the ARM64 memory ordering of the volatile/CAS pair (read only, not tested; the host is x86-64).

## Laptop compile: pending

## Second review: pending
