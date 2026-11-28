# switch-parse-fixes (engine review 2026-11-28, item 9, marker ml-er9)

## What
Switches that read "0", "off" or "false" the wrong way now read them as their docs say:
- **ntdll-unix `MADEIRA_WIDE_USER_VA` and `MADEIRA_NO_IMAGE_RETIRE`:** only "1" turns them on. Before, any value did, "0" too.
- **ntdll-unix `MADEIRA_X64_RWX_PLAIN`:** "1" = on, "0" = off, anything else = auto (the unset behaviour). Before, every value except one starting with "0" was on. Its sister `MADEIRA_WOW_RWX_PLAIN` already parses this way.
- **App `MadeiraConfig.flag()`:** "0", "off", "no" and "false" (any case) mean off. Before, only "0" did. 198 call sites use this reader (grep); nothing else in them changes.
- **GameRecommendations.swift:** the 16 dead lines `env.MADEIRA_LOCK_ORPHAN = stamped` are removed (the review counted about 10). The one meaningful `env.MADEIRA_LOCK_ORPHAN = 0` line stays (GameRecommendations.swift:2022).
- **tests/host/check-game-recommendations.py:** updated for those removals.

## Why (evidence, 0.2.180 pristine)
- **WIDE_USER_VA and NO_IMAGE_RETIRE.** virtual_ios.c:27463 `if (disabled < 0) disabled = getenv( "MADEIRA_WIDE_USER_VA" ) ? 1 : 0;` and :41036 `... getenv( "MADEIRA_NO_IMAGE_RETIRE" ) ? 1 : 0;`. Their own comments say "=1" (:27457, :41026). So a tester's `= 0` turned the 128 TB claim ON, and turned the fixed-base handoff OFF (part3b-virtual-rest.md).
- **X64_RWX_PLAIN.** virtual_ios.c:19870 `v = !s || !*s ? -1 : (*s == '0') ? 0 : 1;`, so `false`, `no` and `off` meant ON. The WoW switch at :19793 is `(*s == '1') ? 1 : 0` (part2-virtual-a.md).
  - The catalog note already documents unset / 1 / 0 (build/tools/gen-config-catalog.py:896).
  - The shipped list (GameRecommendations.swift:3024) and the queued project-zomboid-rec-v3 and sts2-rwx-plain lists all write `= 1`, which is unchanged.
  - The per-call re-read and the Unity latch (part2) are not touched here.
- **flag().** MadeiraConfig.swift:234-238 `/// other than "0" means on.` ... `{ return v != "0" }` (part9-config-wine-dlls.md). The C reader `madeira_cfg_bool` accepts 1/on/true/yes (build/madeira_cfg.h, per part9).
- **LOCK_ORPHAN = stamped is dead.**
  - The only reader is wine/dlls/ntdll/unix/sync.c:5138-5139: `const char *mode = getenv( "MADEIRA_LOCK_ORPHAN" ); if (mode && !strcmp( mode, "0" )) return;`. Checked: it tests only "0", so "stamped" behaves as unset. grep finds no other reader in app/, build/ or wine/.
  - The catalog itself says "Default and stamped: only a lock seen held by FEX can be released" (ConfigCatalog.generated.swift, the env.MADEIRA_LOCK_ORPHAN row).
  - Lines removed at GameRecommendations.swift :207 :276 :355 :420 :469 :542 :610 :807 :853 :974 :1031 :1254 :1323 :1411 :2104 :3140 (part5-process-launch.md, "[DEAD] env.MADEIRA_LOCK_ORPHAN = stamped").

## Games
- **No reported failure is tied to these parsers.** These fixes remove a trap for testers who copy `= 0`, `= off` or `= false` lines. *Inferred, not proven.*
- **X64_RWX_PLAIN** is set by Project Zomboid (GameRecommendations.swift:2876 after zomboid-rec-v3) and Slay the Spire 2 (:3024). Both use "1" and keep their behaviour.
- **LOCK_ORPHAN lines** were in the lists for RDR2 (Steam/other), GTA V Enhanced/Legacy/GTA IV, Horizon Zero Dawn, Dark Souls III, Horizon Forbidden West, Ratchet & Clank: Rift Apart, Rockstar Launcher, Battle.net, Steam Big Picture, L.A. Noire and InnerSpace. Their behaviour does not change: the line was a no-op.
- **List versions are not bumped.** GameRecommendationsApply.swift:299 stamps `id#version#fileHash`, so an untouched config Madeira wrote is rewritten once without the line (:203-213). A config the player changed keeps the line, which still does nothing.

## Off switch
None. This is a parse-only fix, and the documented values keep their meaning:
- `1` and `0` for the three ntdll keys;
- `0` and `1` for every `flag()` key.
Only undocumented spellings change. The removed recommendation lines were no-ops. Put a line back by hand if wanted:
```
env.MADEIRA_LOCK_ORPHAN = stamped
```

## Online
- getenv/setenv thread safety, for the X64 re-read that this patch does not change: https://evan-jones.appspot.com/setenv-is-not-thread-safe.html (cited in part2).
- Upstream (FEX-Emu, WineHQ, DXMT): nothing found. These are Madeira-only switches. Searched on GitHub only; gitlab.freedesktop.org is blocked.

## Credit
None.

## Test (iPad log)
- `env.MADEIRA_X64_RWX_PLAIN = false` now logs `[x64-rwx] MADEIRA_X64_RWX_PLAIN=false -> 64-bit guest RWX memory is plain read/write once Unity's mono-2.0-bdwgc.dll is mapped`, the auto mode. Before, it said "in every 64-bit process".
- `env.MADEIRA_WIDE_USER_VA = 0` now still prints the `ml990: ... user_space_limit ... -> ...` clamp line.
- An app switch set to `off` behaves as off.
- A game whose recommended config Madeira wrote and nobody changed logs `[recommended] <title>: <id> vX written (updated)` once after the update.

## Needs rebuild of
ntdll-unix (virtual_ios.c) and the app (MadeiraConfig.swift, GameRecommendations.swift).

## Hand-merge notes (other queued list patches)
- **Dry-run clash check:** on pristine and on pristine + this patch, every queued patch that touches these files gives the same FAILED / "Reversed" counts (114 patches checked; method in REVIEW.md).
  - project-zomboid-rec-v3 (both patches) and recommended-working-configs (both patches) still apply cleanly on top.
  - check-game-recommendations.py then passes with them applied.
- **rockstar-pipe-timeout** has `env.MADEIRA_LOCK_ORPHAN = stamped` as **context** in its rockstarLauncher hunk (its patch line 141). That patch already fails 16 hunks on 0.2.180 (it is applied in the tree: `ROCKSTAR_PIPE_TIMEOUT` appears 7 times). If it is ever re-based, drop that context line.
- **innerspace-qt-gpu and la-noire-recommendation** *add* the `stamped` line. Both lists are already in 0.2.180 (GameRecommendations.swift:3134, :2093), and their patches fail 5 and 4 hunks there. If either is re-applied, leave the line out: the new assert in check-game-recommendations.py refuses `env.MADEIRA_LOCK_ORPHAN = stamped` in any list.
- **The ConfigCatalog choice `("stamped", "Only stamped locks")`** for the key (upstream-615-ubisoft-split 0006 context, and the generated catalog) stays. It is still a valid spelling of the default.
- **No new env key.** No ConfigCatalog change is needed.
