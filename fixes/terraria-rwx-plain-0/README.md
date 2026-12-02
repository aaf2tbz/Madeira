# terraria-rwx-plain-0 (config only, no code)
Add a recommended-config entry for Terraria (Steam 105600) in GameRecommendations.swift (none exists today):
    env.MADEIRA_EC_HOOK_TRACE = 0
    env.MADEIRA_WOW_RWX_PLAIN = 0
Evidence: 0.2.183 iPad, 1 run each. Without the line: freeze, presents stuck at 6999 / 21571, thread spinning at 100% in a ~25-byte guest loop, '[mono-site] ml1280 plain guest RWX: SMC detection disabled after the backpatcher was found' (zip terraria-freeze-183-2026-11-30.zip). With the line: '[20:32:55.493] detach-wait: presents=6849' -> 'presents=13788 elapsed=300s', 0 [mono-site] lines (zip terraria-rwxplain0-183-2026-11-30.zip). Two passing runs (run 2 walking, presents 4082 -> 15848); cause is still "likely", not proven.
Off switch: remove the line (the entry is data only).
Retest on 184: Terraria (2nd run + walking), plus 32-bit Wine Mono games that use the DEFAULT (unset) RWX_PLAIN: FEZ. Games that set it to 1 on purpose (Escapists 2, Breakneck, Phoenix Wright trilogy) are unaffected by this entry.
Status: Needs second review (only step left); build thread to include only after review.
