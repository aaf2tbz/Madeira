# REVIEW quit-force
- [ ] Swift typechecks (Self.quitForceExitAfter inside non-isolated closure; MadeiraConfig.get usage)
- [ ] exit(0) from main-queue asyncAfter safe (same as closeForPoolRestart)
- [ ] Dock/Steam sessions skipped (`dock`)
- [ ] Off switch works from a game's config
- [ ] Device test: BD2 Quit game -> [quit-force] ~30 s later, no music after
- [x] v2: off switch reads gameValue first (laptop review fix)
