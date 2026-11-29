# auto-lines-record: jit-pool-auto writes through the shared Get Help writer (for build 183)

Thread "Run the Get Help server (fresh 2)", Nov 29 2026. Base: source/madeira-0.2.181. Diff: auto-lines-record.diff (`patch -p1` dry-run OK on 181; NOT compiled).

## Why
`JITPoolAuto.added(to:)` (LibraryBCD.swift:310-339) writes `pool-split = 1` and `env.MADEIRA_X64_IMAGE_NOCOPY = 1` straight into the game's file and keeps no record, so nobody (Undo, Get Help) can tell them from the player's own lines. GetHelp.swift already has blocks with a source tag `auto-tune:<rule id>` (Record.Block, line 307; `Source.autoTune`).

## Change
In `JITPoolAuto.apply` write the two missing lines with `GetHelp.apply(..., source: .autoTune("jit-pool-auto"))` (the existing shared writer, which saves the Record; header becomes "# Auto-tune added these", which the server's "Get Help added these" try counter does not count), so Reset to clean state and an AutoTune takeOut can take them out and Get Help can see who added them. Do not change which lines are added. Cyberpunk is handled separately by pending-prs/cyberpunk-strip-nocopy.

## Off switch
`env.MADEIRA_JIT_POOL_AUTO_RECORD = 0` keeps today's behaviour (no record). Existing `env.MADEIRA_JIT_POOL_AUTO = 0` still turns the fixer off.

## Limits
Lines added by 181 and earlier have no record; they stay unmarked.

## Decided after review (Nov 29)
- No "Undo auto-tune" button exists in 181 (only `resetToClean` and an AutoTune takeOut call `undoAutoTune`); the header text still says so. Adding a button is NOT in this diff.
- `GameRecommendationsApply.isAddedHeader` now also recognises "# Auto-tune added these", so Recommended settings still treat these lines as Madeira's tail (otherwise Reset to Recommended and list updates would see them as the player's).
- The comment is no longer written once per line.
- Side effects while the switch is on: Reset to clean state now takes pool-split and NOCOPY out (before it left them); a Get Help answer that sets pool-split or NOCOPY removes the whole jit-pool-auto block (the other line too).
