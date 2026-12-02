# cs2-volatile-metadata (for 185) rev=2

Online: https://github.com/metalsharp/MetalSharp-Wine/pull/172 (Avery Felts, merged Dec 1 2026, commit c7136c8, dlls/ntdll/signal_arm64ec.c, +48). FULL diff read (git fetch of the PR branch, not a summary). Licence: file header is LGPL-2.1-or-later (checked in the file), as Wine. Not BCD, not AGPL. Credit: MetalSharp-Wine / Avery Felts.

Proof (our 184 CS2 log, logs-inbox/cs2-184-2026-12-01-2054.txt): line 27931 `D 12C Exception: Code: C0000005 Address: 71ED6B693F AV READ of 8`; tier0.dll base 0x71ED660000 (line 16364) -> tier0.dll+0x5693f, the tier0 offset the PR's message names. Line 28158 `[child-end] cs2.exe status=0xc0000005 lived=110.02s`. That this fix cures our crash is UNPROVEN.

Files: 0001-ntdll-cs2-volatile-metadata.patch (the PR diff + our env gate; `patch -p1` in the wine tree; dry-run applies cleanly to MetalSharp's parent file, NOT yet checked against our wine tree, not compiled). 0002-cs2-recommended-config.patch (Counter-Strike 2 list version 2 -> 3, adds the line; diff against the 0.2.181 GameRecommendations.swift; applies there).
Difference from the PR: only the env gate (code default off). Everything else is the PR verbatim.
Switch: `env.MADEIRA_CS2_VOLATILE_STRIP = 1` in CS2's own config (on, Cameron Dec 2). Off = remove the line or set 0 (needs a new session). Path-gated to ...\game\bin\win64\cs2.exe.
Risk: ordered accesses slow CS2 (unmeasured). Our log line 4300 shows volatile metadata loaded for module 71F5B80000, so the strip has something to act on.
Retest: CS2 on 185, 3 launches, pass = past 110 s with no AV READ of 8 at tier0.dll+0x5693f or rendersystemdx11.dll+0x4a74e.
