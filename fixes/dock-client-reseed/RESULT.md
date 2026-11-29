# RESULT dock-client-reseed (laptop, 0.2.180, after steam-pin-client)

applies (p1 clean after steam-pin-client; SteamRuntime.swift hunk offset 10)

Typecheck: whole-app swiftc -typecheck (xtool iOS SDK) with delphi-x87, steam-pin-client, dock-client-reseed, unity-vdcfg, quit-force applied together in that order: only the known baseline error (ContentView Squeeze iOS 17.5); no warnings in the patched files.

Review: FAIL (small UI fix needed before the switch is turned on; off by default, so no effect on the shipped default)
- Real: while reseed runs, `dock.clientInstalled` stays true, so the view keeps the clientInstalled branch: no progress is shown, and the game Start buttons stay enabled (`.disabled(!game.installed || !dock.clientInstalled || !signIn.signedIn)`). A player can start a Dock game with the Steam folder half moved. The API review was right; the author's "button hidden while dock.preparing" is wrong.
  Fix: add `|| dock.preparing` to the game buttons' .disabled, and in the clientInstalled branch show `if dock.preparing { HStack { ProgressView(); Text(dock.progress) } } else { Button(...) }`.
- OK: SteamRuntimeInstaller is an actor, so busy/reseeding are safe. Move/rollback logic is right; backup kept if any item fails to come back.
- Notes: the backup folder stays forever after success (disk space, nothing tells the player); depotcache/appcache/registry.vdf move with the client; doc comment for `reseeding` sits after the var. No ConfigCatalog entry for env.MADEIRA_DOCK_CLIENT_RESEED.
