# respawn-busybox (engine review E037, marker ml-erE037)

Patch: `respawn-busybox.patch` (`patch -p1` from the Madeira root, against 0.2.180). File: `build/ntdll-unix/process_ios.c` only.

## What
The respawn guard no longer counts copies of a program whose file name starts with "busybox" (busybox64.exe, busybox.exe, any case). A busybox shell script starts each command as a new, short copy of the same exe, which the guard took for a crash loop. Every other guard rule is unchanged, and so is the Fallout: New Vegas case it was written for.

## Why (0.2.180 lines, read)
- Guard rule: process_ios.c:756-768 (same image as the spawner, no "--type=", not under C:\windows\, at least 3 copies ended within 6 s inside 60 s). Code: process_ios.c:831-866. Call site: process_ios.c:1993 `if (ios_respawn_guard_stop( &params->ImagePathName, &params->CommandLine )) return STATUS_ACCESS_DENIED;   /* respawn-guard */`.
- Nothing in that rule exempts a multi-call tool. busybox64.exe starting busybox64.exe passes `ios_respawn_same_path` (:844). It is not under C:\windows\ (:845, so it is in the game folder). It has no --type= (:846).
- What the player saw: plans/app-review-2026-11-28/parts/part5-help.md:70 quotes the screenshot tModLoader/library-alert-kept-restarting_run2-busybox-box.jpg: "tModLoader kept restarting itself (busybox64.exe), so Madeira stopped it." That text comes from LibraryBCD.swift:401.
- tModLoader ships LaunchUtils\busybox64.exe, busybox-sh.bat and ScriptCaller.sh (logs/tmodloader-2026-11-24/result-direct-dotnet.md, the folder listing).
- I found no device log with a `[respawn-guard] image=...busybox64.exe` line. logs/tmodloader-2026-11-24/ has no busybox line (I grepped it), so the evidence is the screenshot text above.

## Games
- tModLoader: the guard is what stopped this run. That much is sure, because the app's message names busybox64.exe. Whether tModLoader then boots is **unproven**. The next things it may hit:
  - The 64-entry tables that engine-review-fixes slot-reuse (ml-er3) frees (inferred, part5-process-launch.md:26).
  - The open dotnet/arguments issues in pending-prs/steam-direct-user-args and dock-launch-entry-fallback.
- Any other game whose launcher is a busybox script: inferred.

## Off switch
The new behaviour is on by default. It is read once and cached. Only "0" turns it off; any other value keeps it on.
```
env.MADEIRA_RESPAWN_BUSYBOX = 0
```
`0` brings back the old behaviour, where busybox copies count again. `env.MADEIRA_RESPAWN_GUARD = 0` still turns the whole guard off, as before (process_ios.c:840).

ConfigCatalog note (new key, for the build thread to add to gen-config-catalog.py next to env.MADEIRA_RESPAWN_GUARD):
- category "Wine core (ntdll)"
- title "Let busybox scripts start many copies"
- kind bool, default "1"
- note: "ml-erE037, default on: the respawn guard does not count copies of a program whose file name starts with busybox (a busybox shell script, such as tModLoader's start script, starts every command as a new short copy of busybox64.exe). 0: they count, as before."
- sources ["build/ntdll-unix/process_ios.c"]

Not done: KillList.swift:39-40 neverKill lists MADEIRA_RESPAWN_GUARD. The new key is not added there, because that list is for switches that must never be killed, and this one does not need that.

## Online
- tModLoader FAQ, launch chain start-tModLoader.bat -> LaunchUtils/busybox-sh.bat ./LaunchUtils/ScriptCaller.sh: https://github.com/tModLoader/tModLoader/wiki/Basic-tModLoader-Usage-FAQ/5d9c9c72c9c86349abdae4b1030560e03ecbb7ea (link from the finding; I did not re-open it).
- busybox-w32: https://github.com/git-for-windows/busybox-w32 (search result; page not read). The claim "busybox-w32 cannot fork, so it starts commands as new busybox processes" is from general knowledge of busybox-w32. I did not verify it on a page in this session.
- Nothing found about a Wine/FEX respawn guard tripping on busybox.

## Credit
None. No outside code. This patch does not touch any madeira-bcd block.

## Test (iPad log)
- tModLoader through its start script: there must be no `[respawn-guard] image=...busybox64.exe stopped` line. The Library box "kept restarting itself (busybox64.exe)" must not show. There should be many `NtCreateUserProcess: image=...busybox64.exe` lines (process_ios.c:1991).
- With `env.MADEIRA_RESPAWN_BUSYBOX = 0`, the old `[respawn-guard]` line and box come back.
- FNV golden run (from respawn-guard/REVIEW.md): the guard must still stop FalloutNVLauncher.exe.

## Needs rebuild of
ntdll-unix.

## Not chosen
The finding's "better" idea was to count a copy only when its command line matches the previous one. That needs the command line stored in the ended ring (process_ios.c:459 stores the path only), and it could miss a real loop whose arguments change. The name rule is the smallest change.
