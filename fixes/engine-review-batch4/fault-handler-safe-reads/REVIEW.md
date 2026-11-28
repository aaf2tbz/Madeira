# REVIEW fault-handler-safe-reads

## Self-review
- Read each site in 0.2.180: :4355-4385, :7130-7150, :10108-10175 (TEB pick), :10520-10560, :10895-10910, :12715-12800, :13518-13530, :15630-15645, :15735-15745, and ios_fault_read_insn (:2664-2696).
- The helpers keep each site's existing address guard (`>= 0x100000000`, `lr_val >= 4`, etc.); only the load changes. An unreadable word reads 0, which matches no decode mask at these sites (they only print it, or test it against ml-era patterns). The [state-restore] site compares `((insn >> 5) & 31) == 28`: insn 0 gives rn 0, so it does not take that path.
- [av-detail]: `teb` can be NULL there; then `t` is NULL and the line prints regs=0, as when the CPU area is missing today.
- Offsets kept: CPU area at TEB+0x1788 via `&t->ChpeV2CpuAreaInfo`, state at +0x30, rip at state+0x18, rcx/r8 at fx+0x20+8/+0x60. Same as the old code.
- Applies cleanly: yes. Pristine: clean. all3: clean (offsets 23/52), no fuzz. With the other five batch-4 Signals patches, both orders: no fuzz. With bo3-stp-sd-emul + oversize-reserve-min-mb + fh6-keep-jit-regs: clean.
- Host check: the switch and both helpers were extracted from the patched file and compiled with gcc -std=gnu11 -Wall -Wextra (mach_vm_read_overwrite stubbed with process_vm_readv, failing the whole read when any byte is unmapped). Run: mapped word/qword read back; unmapped and page-straddling reads return 0; with MADEIRA_FAULT_SAFE_READS=0 the raw path is taken.
- NOT checked: the call sites were checked by reading only; full compile not possible (no iOS SDK); no device run.

Laptop compile: pending
Second review: pending
