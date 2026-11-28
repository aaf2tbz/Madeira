# REVIEW: vdcfg-path-default

## Self-review
- I read `sysparams_ios.c:3840-3870`, `4190-4200`, `4280-4305` and `9210-9225` in pristine 0.2.180. The patch changes only how `ios_vdcfg_path_enabled` parses the key, the log line it prints, and the hint text in `[vdcfg-mismatch]`. All 5 callers (4198, 8935, 8972, 9130, 9280) keep their logic. They now see "on" by default.
- `[vdcfg-mismatch]` now calls `ios_vdcfg_path_enabled()` (defined at 3851, before this use) to pick its hint, so the text stays true whichever way the key is set.
- Markers: `ml-erE115` appears at 3 places in the patched file.
- Applies cleanly: yes, with `patch -p1 --dry-run` on a pristine copy. No batch-1 patch touches sysparams_ios.c.
- Clash: `pending-prs/shelved/resident-dock/{fix-935a6d7-on-6d5dbf5,resident-dock-on-532a20b}.patch` rewrite the same `ios_vdcfg_path_enabled` body (the `if (on < 0)` and `on = e && ...` lines). They are shelved and based on older trees. If they are ever revived, rebase them by hand onto this parse (on unless "0").
- Host check: I pulled the patched `ios_vdcfg_path_enabled` out into a small C file and built it with `gcc -std=gnu11 -Wall -Wextra`: no warnings. I ran it: unset gives on=1, `1` gives 1, `0` gives 0, `off` gives 0, `yes` gives 1. I did **not** compile the whole sysparams_ios.c (it needs the Wine/iOS headers), so the edited `[vdcfg-mismatch]` dprintf has had no compiler check. I checked by eye that its arguments match: 6 %u values plus the new %s.
- Not checked: the effect on any game. A golden-games pass is needed, as the finding says.

## Laptop compile: pending

## Second review: pending
