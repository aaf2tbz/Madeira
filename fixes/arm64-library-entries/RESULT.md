# RESULT: arm64-library-entries (laptop, 2026-12-01T23:25Z)
- Rebased: applies --fuzz=0 on 183 + 184 steps 02-14 (offset 3). Added as step 15 on fix/build-0.2.184 (steps.tsv, BUILD-BRIEF "185 additions").
- Whole-app Swift typecheck with 02-15: 0 new errors (only Squeeze). Full script on the 36- and 37-step 183: 14 ok; host tests: no new failures.
- Catalog key env.MADEIRA_ALLOW_ARM64_ENTRIES (bool, default 1, App & front end) in gen-config-catalog.py.
- Author-check note: `inspect` is shared with the Steam/GOG/Epic/Battle.net/drive scans, so they now also accept an ARM64 main program (rare) and log the accept line each time they inspect it.
- Launch routing read: madeira_use_arm64ec_for_target returns NO for 0xaa64, so the aarch64-windows set is used. Not device-tested.
