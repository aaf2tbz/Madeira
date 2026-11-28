# engine-review-batch2 (16 patches, on top of the 12 batch-1 patches)

Apply order: batch1-host-test-fixes (fixtures only), fex-ios-apply, respawn-busybox, segv-loop-addr, pool-full-keep, iat-sync-snapshot, diag-log-limits, xprobe-pe-block-checked, vdcfg-path-default, mono-teb-tsd, d3d9-cube-volume-last-row, dxmt-present-pso-check, lazy-fail-log, rs-heap-flags, dev-worker-leak, child-devref (only after dev-worker-leak).

Flags:
- vdcfg-path-default changes a default for every game (golden-games pass needed).
- xprobe-pe-block-checked needs ntdll-unix and DXMT rebuilt together.
- fex-ios-apply: does the IPA build pick up FEX 0001-0027?
- 14 new env keys: regenerate ConfigCatalog.

Check: apply each patch in order on pristine 0.2.180, compile what you can, report rejects and warnings in RESULT.md.
