# gethelp-remove-lines: Get Help answer can say "remove these lines" and the app removes them (for build 183)

Thread "Run the Get Help server (fresh 2)", Nov 29 2026. Base: source/madeira-0.2.181. Diff: gethelp-remove-lines.diff (`patch -p1` dry-run OK on the 181 files; NOT compiled, no Swift compiler here). Server half is LIVE (Worker f1f8d217): the reply carries `remove: [{key, value}]` only for PROVEN findings in the game's own file.

## Change (app)
1. `GetHelp.Answer.remove: [ConfigLine]?` (old apps ignore the key).
2. The Apply screen lists each line as "Remove: key = value". The existing Apply tap runs `GetHelp.removeLines` first (no new button, no new Page case). `GetHelpCore.removeLines` matches `key = value` rows exactly (CRLF OK), takes EVERY copy out, and leaves one comment row per line: `# Get Help removed on <date> (proven wrong): key = value`.
3. `isNoFix` no longer hides the Apply screen when there is a `remove`.
4. Only the game's own file; never madeira.cfg; only on the Apply tap; copy-only sheets ignore `remove`.

## Decided after review (Nov 29)
The first draft restored the lines on Undo through a new `Record.removed`; the reviewer found that path overrides a setting the player changed since, writes an orphan header, is lost by `GetHelpCore.removing`/`undoAutoTune`, and is re-added by Reset to clean state. It was dropped: no record change, no Undo restore. The comment row is the trail; the player (or Reset to Recommended) puts a line back by hand.

## Off switch
madeira.cfg `env.MADEIRA_GET_HELP_REMOVE = 0` (removal and the "Remove:" rows off). Server: Worker variable `LINE_CHECK = off`.

## Limits
- A row with a trailing comment, or another value, stays (then Apply says "already has these").
- jit-pool-auto can add NOCOPY again on the next pool exhaustion (the proven rule targets that line). Cyberpunk is handled by pending-prs/cyberpunk-strip-nocopy; others are not.
- Only one proven rule exists (NOCOPY with a PocoFoundation.dll crash). The donor-pool-mb rule is text only, never in `remove`.
