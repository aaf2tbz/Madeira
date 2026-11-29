# mem-split (181 Get Help thread, Nov 29 2026) — for build 183. LOG ONLY.
Every `[app] iOS memory warning #N` line gets a tail: ` | mem-split: donor X/Y MB (G guarded), swap file Z MB, JIT pool U/S MB`, from the same figures the overlay uses (madeira_swap_overlay_stats, JITPoolMeter). Today the line has only footprint and "MB left", so no report says which tier held the memory (Planet Crafter 181: 5514 MB in use, 629 left; Sleeping Dogs 3307 MB, 788 left).
File: Madeira/LogTrail.swift only (one local function + one call). Marker for fix-markers.sh: `mem-split:`.
Off switch (no rebuild): env.MADEIRA_MEM_SPLIT = 0 (also off with MADEIRA_LOG_TRAIL = 0).
Checks: `patch -p1 --dry-run` clean on the 0.2.181 source copy. NOT compiled (no Swift/iOS toolchain here): the laptop compile check must confirm that `madeira_swap_overlay_stats` (declared in Madeira-Bridging-Header.h) and `JITPoolMeter.current` are visible in that scope and the local function compiles inside the setup method. NOT device-tested. Second review not done.
Online: no PR search done for this log line (nothing to find; our own overlay already reads these figures).
Next: the RAM-based donor cap in plans/memory-defaults-by-ram-2026-11-29.md follows after reports show the split.
