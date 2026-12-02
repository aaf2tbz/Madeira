# REVIEW bo3-int2d-log
- Log only; no change to exception flow (call placed before ios_cmd_exc_ctx, reads only).
- Bounded logging (24 then every 2000th); NtReadVirtualMemory for the 6 bytes, failure just skips.
- Off switch env.MADEIRA_INT2D_LOG=0.
- Pending: laptop compile, second review. Not licensed/BCD code; own code.
