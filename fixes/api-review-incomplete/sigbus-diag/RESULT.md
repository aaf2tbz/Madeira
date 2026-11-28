# RESULT: sigbus-diag

Checked on the Linux laptop against 0.2.180-og.

ALREADY IN 0.2.180 (both halves reverse-apply cleanly: ntdll-sigbus-diag.patch at the root, the FEXCore half as fex-patches 0025-0027 per the engine review). Do not apply; the engine review also warns bo3-stp-sd-emul edits that line, so never stack a fresh sigbus-diag. Review: PASS (shipped, log only).
