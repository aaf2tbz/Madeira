# RESULT: api-review-incomplete (summary)

Checked on the Linux laptop against 0.2.180-og.

Per-folder results are in fixes/api-review-incomplete/<name>/RESULT.md.
| folder | result |
|---|---|
| kk-metal-archive | already in 0.2.180 (identical to shipped 0009) |
| section-views | already in 0.2.180 (later form); 2 should-fix still open |
| sigbus-diag | already in 0.2.180 |
| intel-flags | already in 0.2.180 |
| upstream-615-ubisoft-split | FAIL (see fix/ubisoft-farcry) |
| builtin-vpn | FAIL as written (0.2.32 base; test build only) |
| shared-setup-show-all | PASS |
| app-review-bugs-all | PASS except the stopped-box duplicate |
| vk-bc-decode | PASS WITH NOTES (vk_bc_emul.c not compilable here) |
| mullion-d3d12-ios | PASS as opt-in (not compiled) |
