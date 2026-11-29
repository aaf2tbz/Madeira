# REVIEW: pad-claim-recheck
Fresh subagent review (Nov 25): no must-fix. Compile forms match existing code (assumeIsolated, [weak self], #available gate); no retry storm
(one pending timer, max 40, installTouchWatch registers its recognizer once); flag = 0 is identical to 0.2.100.
Taken: claim only a key window at .normal level with a rootViewController (not Madeira's keyboard window); log "claimed" only if the interaction is really there.
Not compiled, not device-tested. Cause of Matrix's report UNPROVEN (see README).

## Second review (Claude API, Nov 28 2026)
Independent pass by claude-opus-5-5 (adaptive thinking) from the patch, README/REVIEW and excerpts of the 0.2.180 source. It had no compiler and no device, so 'unproven' means not shown by the text it saw. Its source excerpts were incomplete for Wine/FEX/build files, so 'applies' claims are replaced by the real `patch --dry-run` result below.
Apply check (patch --dry-run on merged 0.2.180 tree): pad-claim-recheck.diff: FAIL: already applied/reversed 
**Likely ALREADY IN 0.2.180** (reverse-apply detected): confirm and drop from the queue.
Verdict: FIX_FIRST; off switch: present.
- process item: Cannot confirm the patch applies to 0.2.180. The target file is missing from the excerpts, and the queue notes count claim-recheck as already shipped in 0.2.180. Applying it twice would declare `enum PadClaimRecheck` twice and fail to compile.
- process item: The new config key has no config catalog entry. The checklist requires one for new MADEIRA_* flags. The flag defaults to on and affects every game.
- process item: The patch was never compiled. It uses an API whose existence cannot be verified, and it adds stored properties at a location whose enclosing scope is unknown. If that scope is an extension, the stored `var`s will not compile.
- note: The default is on for every game, including BO3 and OW2. On each UIScene.didActivateNotification (for example, returning from background mid-game) the patch now calls GamepadEventClaim.install and installTouchWatch on whatever key window is current. The REVIEW calls install a no-op when the claim is already there; that is unproven because GamepadEventClaim is not in the excerpts. Smoke-test pad in
- note: The retry logic is bounded: one pending timer, at most 40 tries (~20 s). After the cap, notifications still call claimWindow once each but schedule nothing more. claimTries resets only on success. Fine.
- note: The availability gate `if #available(iOS 18.0, *)` makes `claimed()` return true on iOS 17. On iOS 17 the 'claimed' log never fires and the success check is skipped. This affects diagnostics only.
- note: The NotificationCenter observers are never removed. That is acceptable only if PadHighlight is a long-lived singleton, which is unproven.
- note: The cause of Matrix's report is UNPROVEN, by the README's own admission: "CAUSE UNPROVEN". The patch closes a code hole; it is not a confirmed fix.
- note: There is no test (host or IPadTestHooks) for the no-key-window-at-start path. No credit or licence notice is needed; this is original code.
- conflict: The patch overlaps the root claim in MadeiraApp: "The SwiftUI root claim (MadeiraApp ClaimGamepadEvents) is a second claim". There are two claim paths for one problem. The 'one approach per problem' rule asks the owner to confirm both should stay. MadeiraApp.swift itself is not edited, so there is n
- conflict: The patch is listed among the 0.2.180 pad patches in the Steam Input and upstream-615 0005 rows. If already shipped, this folder duplicates it. If not, nothing else in the queue edits PadHighlight.swift; the checklist shows only file-level overlaps, none on this file.
