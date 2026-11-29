# REVIEW auto-fix
Status: written Nov 29, NOT compiled, NOT reviewed by a second reader. Needs a fresh reviewer and a laptop compile before a build. Server diff typechecks (tsc: only the old discordbot.ts / history2.ts errors), not deployed.
Get Help thread read the server diff (no clash). Done after it: app skips auto-tune lines. Open: server test, fresh Opus review.
Off switch: present (see README).
Check when reviewing:
- AutoTune.swift `judge`: the new first `else if let rule = pick(...), needTwice, s.seen != rule.id, s.offer != rule.id` then a second `else if let rule = pick(...)`; `seen` is cleared by a played run and when an offer is made. Confirm no path leaves `seen` set forever (a run that fits no rule keeps it; intended).
- `AutoTuneCore.Rule.auto` is `Bool? = nil` and Decodable synthesises it as optional: existing JSON rules still load; `rules(from:)` still requires evidence (jit-pool-auto has two).
- Library.swift `startTrial` after JITPoolAuto.apply; `judge` step 0 drops the trial when the record has no `auto-tune:jit-pool-auto` block.
- Risk (unproven): a game that ran out of pool AND then crashes for another reason loses both lines and gets the rule banned for it. That matches "remove if the game still fails" but may remove a needed pool-split; Undo/Reset to Recommended brings lists back, the player can re-add by hand.
- GetHelpView.swift: `var body` in answerRate (was let); `GameProfile.parse(cfg)` sorted by key; lines sent only for Worked and 60 s or more, scrubbed by PrivacyScrub.line.
- Catalog: three new keys + AUTO_TUNE default now 1: regenerate ConfigCatalog.generated.swift with the real generator instead of this hand edit.
- Server: `vouchLines` writes `ok:<game>:<hash>:<device>` like `vouch`; checkLines drops unknown/never-set keys, values are SAFE_VALUE only; uses `scrub(build)`.
Next rule candidates (each needs a quoted line from our logs first): none claimed here.
