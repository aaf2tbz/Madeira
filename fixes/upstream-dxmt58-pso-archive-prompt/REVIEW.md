# upstream-dxmt58-pso-archive-prompt (DXMT, hand-adapted)

Credit: Shitiz Garg (mail@shitiz.me), willfaust/dxmt PR #58, commit b6fa534 "pipeline archive slots are saved promptly". DXMT Madeira code (rule 5 OK). Upstream commit carries a "Co-Authored-By: Claude Fable 5.2" line: that's upstream's own tooling; nothing here was written with Fable.

Why it is ADAPTED, not cherry-picked: b6fa534 sits on upstream archive commits we don't have (fe0ba66 "archive saves by age", 694f768, 03d4720: slot `first`, madeira_arch_max_age_ns, madeira_arch_open_first). Those fail 3-5 hunks each on our 0.2.181 dxmt. So 01 takes only the two parts that stand alone:
1. madeira_arch_q runs at USER_INITIATED instead of UTILITY (upstream: the utility queue "hardly runs" while a game fills the cores; their PoE2 logs lost 31-82 pipelines per session).
2. On WillResignActive / DidEnterBackground / WillTerminate (observed by name, no UIKit symbol), everything unsaved is saved on madeira_arch_q inside an iOS expiring activity.
Not taken: the second save queue (would need madeira_arch_next made atomic) and age-based hand-over.

Off switch: env.MADEIRA_PSO_ARCHIVE_PROMPT = 0 (same name as upstream). Only matters for games with pso-archive = 1 (off by default; GTA V lines carry it).
Applies: git apply --check clean in dxmt/ of the real 0.2.181 source zip; tests/host/check-pso-archive.py passes with it applied (checked Nov 29, cloud).
NOT compiled (needs iOS SDK; Objective-C). Review: none yet. Needs a DXMT rebuild.
Reviewer: confirm madeira_arch_load runs once per process (else observers register twice), and that dispatch_sync onto madeira_arch_q from the expiring-activity thread can't deadlock with a save in flight.
Test: a pso-archive = 1 game (GTA V): play 2 min, home to background, relaunch; [pso-archive] "leaving the foreground" line appears and the second launch logs fewer compiles.
