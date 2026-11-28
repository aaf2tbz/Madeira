# upload-skip-log: review

## Self-review
- Read the code at every file:line cited in README.md (pristine scratchpad/src/Madeira).
- Applies cleanly: yes. `patch -p1 --dry-run` passes on pristine 0.2.180 and on scratchpad/all3 (all 53 earlier patches; for files all3 lacks, pristine is the same base).
- Clashes: checked out2/out3/out4 and pending-prs patch headers for the same files. See the notes below.
- Host check: Extracted upload_skip_log_on + texture_upload_pitch_ok from the patched file with a stub MTLTexture protocol and format_bytes_per_pixel: `clang -x objective-c -fsyntax-only -Wall -Wextra -Wformat=2` gave no diagnostics. The whole file was not compiled (needs the iOS SDK).
- Not compiled for iOS. Not run on a device.

## Laptop compile: pending

## Second review: pending

Clash note: pending-prs dxmt-create-drain, dxmt-listener-races and dxmt-icey-bg-map-nocopy also patch winemetal_unix.c. Applied after all three (on all3), this patch still applies with offset 37 only.
