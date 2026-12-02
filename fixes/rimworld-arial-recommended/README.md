# rimworld-arial-recommended
Adds a recommended list for RimWorld (App ID 294100): env.MADEIRA_EC_HOOK_TRACE = 0 and env.MADEIRA_ARIAL_FONT = 1. Needs arial-font (0.2.180+ option, pending-prs/arial-font) in the build.
Evidence (iPad, 183, 2026-12-01): without Arial: logs rimworld.log, 94,633 `Code: C0000005 ... AV READ` lines, black screen 4+ min. With it (rimworld-arialfont-183, rimworld-colony-183): readable menu, new colony 3 colonists at 60 FPS. Old 1.4 save: `[child-end] rimworldwin64.exe status=0xc0000005 lived=172.70s`, cause UNPROVEN.
Off switch: env.MADEIRA_ARIAL_FONT = 0 in the game's config (the list is only written for games with no config; Reset to Recommended re-applies).
Games to retest: any game with the Arial line (Planet Crafter/Cult of the Lamb notes) and RimWorld on a pool-split-auto device.
Online: no FEX/DXMT/Proton PR for this (Proton #3633 open, unrelated).
