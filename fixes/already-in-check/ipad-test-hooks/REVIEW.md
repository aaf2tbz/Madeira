# Review: ipad-test-hooks (fresh reviewer, Nov 25 2026, read-only)
Verdict: PASS. Compile: every called symbol exists with matching signature (GameOwnLogs.game/walk/relative/lastLaunch, LogFiles.documents, LibraryEntry.hostURL/hostDrive/steamAppID, GetHelpUpload.listFolder, MadeiraConfig.flag, LogStore.log). No actor-isolation issue.
Public/iPhone/off: unchanged. handle() claims only hosts launch and export-logs (no other handler uses them); exportAtStart returns at once unless id+flag match; new onReceive is inert with pendingSteam nil.
Golden games: low risk (reads/copies logs on a utility queue, deletes only test-hooks/own-logs/<program>; launch reuses launchLibraryEntry).
Notes (accepted): export-at-start uses madeira-summary "Program:" which a new run may rewrite, so use export-logs?steam=<id> for an exact game; a launch link sent while a game runs waits until it ends; games not under C:\ (other drive letter) are not exported; copies are not privacy-scrubbed; MADEIRA_SHARE_GAME_LOGS=0 disables export.

## Second review (Claude API, Nov 28 2026)
Independent pass by claude-opus-5-5 (adaptive thinking) from the patch, README/REVIEW and excerpts of the 0.2.180 source. It had no compiler and no device, so 'unproven' means not shown by the text it saw. Its source excerpts were incomplete for Wine/FEX/build files, so 'applies' claims are replaced by the real `patch --dry-run` result below.
Apply check (patch --dry-run on merged 0.2.180 tree): ipad-test-hooks.patch: FAIL: already applied/reversed 
**Likely ALREADY IN 0.2.180** (reverse-apply detected): confirm and drop from the queue.
Verdict: DROP; off switch: present.
- BLOCKER: The queue checklist says this patch is already in 0.2.180 and is superseded by the test-hooks extension. If it is applied again, the hunks will duplicate or reject: a second `enum IPadTestHooks`, a second `pendingSteam`, and a second `onReceive`/`onOpenURL` line. | evidence: "SavesAndShortcuts.swift | test-hooks vs ipad-test-hooks (already in 0.2.180) | RESOLVED 05:22Z (owner): ... Never apply the old ipad-test-hooks.patch with it. Laptop apply-all test must skip ipad-test-hooks" | fix: Remove ipad-test-hooks from the 0.2.180 queue and mark it DROPPED/shipped in the checklist. Send any further hook changes through test-hooks.
- process item: The patch targets an old base and cannot be checked against 0.2.180 from what was given. All three target files came back NOT FOUND in the excerpts, so no context line could be compared.
- note: 'already_present' comes from the checklist statement only. The 0.2.180 source excerpts were not available, so it is unproven from the source itself.
- note: The off switch is sound as written. Hooks run only for the iPad bundle id and an opt-in flag that defaults to off: "Bundle.main.bundleIdentifier == iPadBundleID && MadeiraConfig.flag("MADEIRA_IPAD_TEST_HOOKS", fallback: false)". Black Ops 3 and Overwatch 2 on iPhone/public builds are unaffected because "guard enabled else { return }" protects exportAtStart.
- note: handle() claims madeira://launch and madeira://export-logs even when the hooks are off: "guard enabled else { ... return true }". This is harmless only if no other 0.2.180 handler uses those hosts. That is unproven from the excerpts; the author's REVIEW.md asserts it.
- note: Minor: String(format: "%02d-%@", i + 1, ...) passes a 64-bit Swift Int to %d. It works for values up to 20 on ARM64, but %ld is the correct specifier.
- note: Minor: run() calls LogStore.shared.log on a background queue ("DispatchQueue.global(qos: .utility).async { run(game) }"). Whether LogStore is thread-safe is unproven.
- note: Config catalog: README says "gen-config-catalog needs `MADEIRA_IPAD_TEST_HOOKS` picked up from SavesAndShortcuts.swift". Whether the 0.2.180 catalog has that entry is unproven.
- conflict: test-hooks (queued) edits the same enum IPadTestHooks in SavesAndShortcuts.swift. The owner resolved this so that only test-hooks is applied.
- conflict: MadeiraApp.swift is also touched by dock-eac-entry and remote-run-status (the onOpenURL/onAppear area). This only matters if ipad-test-hooks were re-applied, which it must not be.
