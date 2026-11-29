# REVIEW: pad-active-sync
Fresh subagent review (Nov 25): no must-fix. Compiles by the same patterns as setActive (queue.async, @MainActor read of applicationState); queue order = main order so
true/false events win correctly; one tiny window (refresh between willResignActive and the state change) is repaired by the next 2 s sync; flag = 0 identical to before;
log only on mismatch. Taken: madeira_pad_output_set_active(appActive ? 1 : 0) on a flip, as setActive does.
Not compiled, not device-tested. Cause of Matrix's report UNPROVEN.

## Second review (Claude API, Nov 28 2026)
Independent pass by claude-opus-5-5 (adaptive thinking) from the patch, README/REVIEW and excerpts of the 0.2.180 source. It had no compiler and no device, so 'unproven' means not shown by the text it saw. Its source excerpts were incomplete for Wine/FEX/build files, so 'applies' claims are replaced by the real `patch --dry-run` result below.
Apply check (patch --dry-run on merged 0.2.180 tree): pad-active-sync.diff: FAIL: already applied/reversed 
**Likely ALREADY IN 0.2.180** (reverse-apply detected): confirm and drop from the queue.
Verdict: FIX_FIRST; off switch: present.
- process item: The patch cannot be checked against 0.2.180. The target file is missing from the supplied source, and the patch was written against an older base. The queue notes suggest it may already be in 0.2.180.
- process item: The new config key has no config catalog entry, and the patch adds no test.
- note: The flag defaults to ON for every game, including BO3 and OW2. The off switch only exists as "= 0": "env.MADEIRA_XINPUT_ACTIVE_SYNC = 0: as before". That flag() defaults to true when unset is unproven, since flag() is not in the excerpts.
- note: None of the symbols the patch uses appear in the excerpts, so they are unproven: `queue`, `active`, `setActive`, `updateTimer()`, `sample()`, `touchState.clear()`, `keyboardMouse`, `PadKeyboardMouse.shared.releaseAll`, `madeira_pad_output_set_active`, `LogStore.shared.log`, `profileTimer`. Compile status: "Not compiled, tree-sitter parse 0 errors, not device-tested."
- note: Threading: applicationState is read on main and applied later on the queue: "let appActive = UIApplication.shared.applicationState == .active" then "queue.async { [self] in". The ordering claim (queue order = main order) depends on setActive also using queue.async from main. That is unproven here.
- note: Behaviour risk: the sync also forces the poll OFF ("active = appActive" when appActive is false). It runs every 2 s and on every connect. Any state where applicationState is not .active while the game is in use (e.g. iPad multi-window or Stage Manager focus moves) would zero pad input and clear touch. The willResign path presumably does the same, so this may be harmless, but that is unproven. Cons
- note: The mismatch log is guarded by "guard active != appActive else { return }", so the 2 s timer does not spam the log.
- note: The cause of the Matrix report is stated as UNPROVEN by the author: "UNPROVEN as his cause: his log has no line showing `active`." This is a diagnostic-plus-guess fix.
- conflict: GamepadInput.swift is also touched by upstream-615 0005 (ubisoft-farcry, beginPadSession guard list) and by the Vuqar05 c03cb1b Steam Xbox identity port. The checklist says these do not touch syncActive lines, but the line-level check is unproven while the file is missing.
- conflict: Possible double application with the copy already in 0.2.180, as the checklist implies ("0.2.180 pad patches (... syncActive ...)"). Resolve before the apply-all run.
