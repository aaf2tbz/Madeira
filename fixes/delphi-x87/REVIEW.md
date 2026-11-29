# REVIEW delphi-x87-1 (author's check, Nov 29) — needs laptop typecheck + independent second review

- Applies clean with patch -p1 --dry-run to 0.2.180 Library.swift.
- Signature checked: found 5 times in the BD2 exe, first at 0x2d9c; it is Delphi's Move (fild [eax], [eax+8], [eax+16], [eax+24] then fistp). A non-Delphi program could contain the same 11 bytes only by compiling the same loop; effect would just be full x87 for it (slower, not wrong).
- launchWindowsPath, hostURL, peMachine, isBatch, servicesScript, MadeiraConfig.get, LogStore.shared.log are all used the same way elsewhere in Library.swift (epicParent, applyEnvironment).
- FEX_X87REDUCEDPRECISION is already in WineProcessBridge per_launch (ml1184), so our value beats madeira.cfg and is unset at session end; a game's own config line still wins (applied later).
- Read cost: up to 24 MB per launch, 4 MB chunks, carry of 10 bytes for matches across chunk edges.
- Reviewer to check: `let part = try? handle.read(upToCount:)` in a `while ..., let` compiles on the project's Swift (5.x/6.4) as Data?; `Data(window.suffix(...))` fine. Games launched through Dock/Steam direct path use launchWindowsPath too; a game whose exe is on another drive returns nil (no change).
- Does NOT cover a Delphi program started as a child of a non-Delphi launcher (the env is per launch, set from the main exe). BD2: setup is Delphi and its child starter inherits the env, so fine.
Verdict: PASS pending compile; no behaviour change for non-Delphi programs.
