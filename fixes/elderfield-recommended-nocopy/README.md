# elderfield-recommended-nocopy (Swift recommendation row, our own list)

Written Nov 28 2026 by thread "Get Elderfield past its start screen". Patch made against Nightly 0.2.180 source (app/Madeira/GameRecommendations.swift, tests/host/check-game-recommendations.py). WRITTEN, NOT COMPILED, NOT DEVICE-TESTED. Build thread: run `patch --dry-run` and tests/host/check-game-recommendations.py first (the hunk line numbers are approximate, context is from the real file).

## Why (evidence)
Sentry GET-HELP-LOGS-2GZ (0.2.100, iPad19,1, Nov 25): first launch ran six one-time vcredist installers in the same session, then `[jit-pool] EXHAUSTED (image 0x71cceb0000+0x13376000): want=0x13378000 ... largest=0x74000 ... FAILING the load`, `Failed to load NW DLL ... nw.dll: Not enough memory`, exit 7.
The `[game-cfg]` line of that run lists only MADEIRA_EC_HOOK_TRACE; the report's config shows `pool-split = 1` and `env.MADEIRA_X64_IMAGE_NOCOPY = 1` under "Added by Madeira: this game ran out of JIT memory" (added after the run).
Nov 21 run (0.2.72, GET-HELP-LOGS-1NS) had NOCOPY active and `nw.dll ... mapped without a pool copy`; it then reached the sandbox wall instead.

## What it does
New recommendation list for Steam 3195440 (folder "welcome to elderfield - full game"): EC_HOOK_TRACE=0, MADEIRA_X64_IMAGE_NOCOPY=1, pool-split=1 from the first launch (what the automatic fix adds after the failure). Same pattern as pending-prs/diva-recommended-nocopy.

## Switch
Per-game config lines. Off = delete the two lines from the game's own settings (or env.MADEIRA_X64_IMAGE_NOCOPY = 0). Only Elderfield is affected.

## Test
Fresh Elderfield install (first launch, installers pending): no `[jit-pool] EXHAUSTED`, `nw.dll ... mapped without a pool copy`. Not a fix for the sandbox stop (that is token-secattr-empty, unproven).
UNPROVEN: that the installers are what used up the pool (log shows both in one session; pool-use per step not checked). Not checked: whether a list row is applied before the installers run on a first launch.
