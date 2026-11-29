# RESULT: hadron-wine-picks

Checked on the Linux laptop against 0.2.180-og.

## Compile: FAIL as written (INERT)
All four patch wine/dlls/ntdll/unix/virtual.c and signal_arm64.c. Madeira does not build those: build/ntdll-unix/build.sh compiles build/ntdll-unix/virtual_ios.c (line 282) and signal_arm64_ios.c (line 285). So as written none of them changes the app. Not compiled.

## Review (against what Madeira really builds)
- 0001 unaligned shared image section -> private copy: ALREADY IN 0.2.180 in its own form: virtual_ios.c:27874 ios_shared_section_private ("loaded like any other writable section ... One log line names each section", on by default). DROP.
- 0002 exception frame that can't be written -> end the process: ALREADY COVERED in 0.2.180: virtual_setup_exception (virtual_ios.c:32157, "ml262 LIVELOCK FIX") validates the frame outside the thread stack and aborts the thread instead of looping. Different choice (thread, not process) for the same hang. DROP, or decide thread vs process as one change. REVIEW item 1 (WX_EXCLUSIVE_HOST): moot here; that block is Hadron-only and the define is not in our tree.
- 0003 keep signalling until usr2_handler runs: NOT in 0.2.180 (signal_arm64_ios.c:17296 syscall_dispatcher_return_slowpath is still a bare `raise( SIGUSR2 )`). Worth PORTING into signal_arm64_ios.c: our own log already shows SIGUSR2 arriving on the wrong thread ("[sig-noteb] SIGUSR2 (set-context) on a TEB-less thread", usr2_handler, signal_arm64_ios.c:17148, ml483). Port notes: the pending flag must sit with our thread data and be checked after the ml483 TEB check; keep that check first.
  - REVIEW item 2: SIGUSR2 in 0.2.180 (build/ntdll-unix, build/wineserver, app/Madeira, FEX/Source): only the handler install (:17273), the raise (:17298) and server_ios.c:7331 (block set). Nothing else of ours sends it. OK.
  - REVIEW item 3: as written it loops forever (pthread_kill + sched_yield) if the signal never arrives: a full core burned for good, with one ERR at try 1000. Suggest a bounded loop (e.g. after 1000 tries, nanosleep 1 ms per try) so a stuck thread is visible but cheap.
  - Hadron's claim that sigprocmask is process-wide on Darwin is not verified here.
- 0004 switches: fine, but they belong in the _ios.c files.
- Collisions: no other queued branch touches usr2_handler or syscall_dispatcher_return_slowpath (bo3-stp-sd-emul, fh6-keep-jit-regs, pp-unix-fixes, oversize-reserve-min-mb are elsewhere in the file).

(Same patches as on fix/vkd3d-kk-null-and-raw-view: checked byte for byte; only CHECK.md is new.)


## Wine PE compile (2026-11-29T04:36Z, laptop)
Syntax-only compile with llvm-mingw clang (Wine's own headers, widl-generated COM headers; script ~/madeira-laptop-tools/pe.sh), each file before and after the patch on 0.2.180-og.
OUT: all four patches touch wine/dlls/ntdll/unix/*.c, which Madeira does not build (see above); nothing PE to compile.
