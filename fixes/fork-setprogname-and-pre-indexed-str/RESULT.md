# RESULT: fork-setprogname-and-pre-indexed-str

Checked on the Linux laptop against 0.2.180-og.

## Compile: ALREADY IN 0.2.180 (both). Do not apply.
- setprogname copy: env_ios.c:550 already has `static char progname[256]` + snprintf; tests/host/check-progname-copy.py already exists and PASSES on the unpatched tree.
- pre-indexed STR/STRB/STRH: signal_arm64_ios.c already has ios_store_imm9_writeback (line 2321) and the four `((insn >> 10) & 3) != 2` tests. Only the Jump King asserts in tests/host/check-jit-alias-write-fault.py are missing.
- DANGER: a forced apply (patch -p1, the all-fixes test) adds a SECOND ios_store_imm9_writeback (hunk 1 lands with fuzz 1) and rejects the rest: a duplicate definition, build break. Leave it out of the apply-all.
- Duplicates asked for: with pp-unix-fixes none (different functions); with upstream-615-ubisoft-split 0003 see that branch's result.

## Review: PASS (code is correct, already shipped)
- Writeback handles SP (31), LR (30), FP (29) outside __x[]; STTR (bits 11:10 = 10) still excluded.
