# REVIEW: dock-client-reseed
- Never automatic; button hidden unless env.MADEIRA_DOCK_CLIENT_RESEED = 1.
- Moves, never deletes, until prepare() succeeds; rollback restores moved items.
- Known weakness: rollback removes the backup folder even if some item failed to move back (try?). Reviewer: decide whether to keep the backup on rollback failure.
- Second review: PENDING. Compile: PENDING.
- Second review (subagent, 2026-11-28) found: (1) rollback deleted the backup unconditionally and did not remove files prepare() had already written; (2) a fixed move list would leave package top-level files (Steam.dll etc.) and make prepare() fail on conflict. FIXED: now every top-level item except steamapps, userdata, config, logs, dumps, ssfn*, backup folders moves; rollback removes new items, moves old ones back and deletes the backup only if all are back. Not re-reviewed after the fix.
- FIXED after review (not re-reviewed yet): a `reseeding` flag now blocks prepare() while reseed runs (prepare() wraps prepareFiles(); reseed calls prepareFiles directly). Old note: reseed() did not set `busy` (prepare() sets it itself and would throw if reseed did), so another prepare() could interleave at an await. The button is hidden while dock.preparing, which covers the UI path.
- SteamLog checked: internal enum SteamLog.event(_:) in SwiftSteam/Helpers/SteamLog.swift, same module, already used by MadeiraDockView.swift. OK by reading; not compiled.
- Re-review after fixes (subagent, 2026-11-28): no real problems found. Minor, left as is: on a failed run, new files whose names did not exist in the old client stay mixed in; registry not rolled back (rewritten to the same root, probably harmless). Not compiled.

## Second review (Claude API, Nov 28 2026)
Independent pass by claude-opus-5-5 (adaptive thinking) from the patch, README/REVIEW and excerpts of the 0.2.180 source. It had no compiler and no device, so 'unproven' means not shown by the text it saw. Its source excerpts were incomplete for Wine/FEX/build files, so 'applies' claims are replaced by the real `patch --dry-run` result below.
Apply check (patch --dry-run on merged 0.2.180 tree): dock-client-reseed.patch: p1 OK
Verdict: FIX_FIRST; off switch: present.
- process item: Nothing in the patch blocks other Dock actions while files are being moved and the pinned client downloaded. The busy/wine checks run only once, at the start of reseed(). The author's claim that the button is hidden while dock.preparing is wrong: the button sits in the clientInstalled branch, which 
- process item: Cannot confirm the patch applies. Both target files are missing from the 0.2.180 excerpts, but the patch edits them as existing files (context hunks @@ -83 and @@ -217). It also needs SteamRuntimeFiles.isPinnedClient from steam-pin-client, which is not in the excerpts or in the queue conflict table.
- process item: No config catalog entry for the new key.
- note: Default is safe for BO3/OW2 and other games: the code is UI-triggered only, runs behind a flag defaulting to false, and touches no Wine, FEX or graphics path.
- note: Thread safety is unproven. Whether SteamRuntimeInstaller is an actor cannot be seen. If it is a plain class, `busy` and `reseeding` are racy. SteamRuntimeFiles.lastConflict is shared static state written from the installer and read in the view.
- note: The keep-list covers more than the README says. The README lists steamapps, userdata, config, logs, dumps, ssfn*, but the code also keeps `.dock-*`. Meanwhile top-level depotcache, appcache and the registry files DO move, which may affect installed games and the saved sign-in (sign-in survival is unproven, as the README admits).
- note: Evidence: `|| n.hasPrefix(".madeira-client-bak-") || n.hasPrefix(".dock-")`.
- note: On success the backup folder (the full old client) stays inside the Steam folder forever. Nothing cleans it up or tells the player about the disk space. Whether prepareFiles() treats unexpected folders in the Steam root as a conflict is unproven.
- note: Rollback leaves behind files prepare() wrote under new names, and does not roll back the registry. The author knows and accepts this.
- conflict: Hard dependency on pending-prs/steam-pin-client (same file SteamRuntime.swift). It must be applied first, and the checklist does not list this.
- conflict: dock-offline-vpn-recheck touches MadeiraDock.swift (a different file). Whether it overlaps the `MadeiraDock.prefix` usage is unproven. The laptop's dock-patch grep was cut off in the notes.
- conflict: Other Steam Input / Dock pieces (steam-sdl3-x64 'SDL init in Dock', dock-eac-entry) might touch MadeiraDockView.swift. This is unproven; the apply-all test should check it.
