# auto-fix: "Fix this game" with learn, retry and clean-up (for build 183)

Thread "Build one-tap auto-fix for games", Nov 29 2026 (Cameron said yes). Base: source/madeira-0.2.181. `auto-fix.diff` (`patch -p1`, dry-run OK on 181; apply AFTER pending-prs/auto-lines-record). Server pieces in `server/` (typechecks, not deployed). NOT compiled (no Swift here), not device-tested.

Online: nothing to copy and nothing found that does it better. Winlator/GameNative ship per-game community config files the player picks by hand (bannerhub community configs, GameNative discussions #160); Lutris installer scripts and ProtonDB are lists a person reads. None rolls a setting back by itself when the game still fails. Links: github.com/utkarshdalal/GameNative, the412banner.github.io/bannerhub-site/configs.html, github.com/lutris/lutris. Our own pieces already existed: Get Help Apply/Undo, AutoTune (181), shared-configs.

## The four asks, one approach each (nothing duplicated)
1. **Learn from what works.** Already: Get Help "Yes it worked" -> vouch -> 3 devices on 3 networks -> Cameron's review -> signed /shared/configs -> app uses it as recommended settings. New: a **Worked** rating (/rate) after 60 s or more also sends the game's own config lines; the server runs them through `checkLines` (known per-game keys only) and counts the device once with the SAME vouch store (`shared.ts vouchLines`). No second store, nothing applied without the 3-device rule and Cameron's approval.
2. **Retry on crash.** AutoTune (181) already picks a rule from the run's log, offers it, judges it by the next run and tries the next rule. New: a rule is offered only when two failed runs in a row fit it (`State.seen`), off with env.MADEIRA_AUTO_FIX_TWICE = 0. AutoTune is now on by default (env.MADEIRA_AUTO_TUNE = 0 off); it only reads logs until the player taps.
3. **Clean up after itself.** `jit-pool-auto` is added to the rule table as `auto: true` (never offered, only judged). Library.swift starts a trial after JITPoolAuto writes its lines; if the next run crashes/is killed/runs out again, `verdict` takes both lines out through `GetHelp.undoAutoTune` and bans the rule for that game. Needs auto-lines-record (writes the lines as block `auto-tune:jit-pool-auto`); without it the trial is dropped harmlessly.
4. **One button.** Game details > Advanced > "Fix this game" (`AutoFixSection`, GetHelpView.swift): applies the waiting offer (same writer, same record), lists what was added, Undo. With no offer it says so and points to Get Help. Never applies anything on its own.

## Off switches
env.MADEIRA_AUTO_TUNE = 0 (everything), MADEIRA_AUTO_FIX_BUTTON = 0, MADEIRA_AUTO_FIX_TWICE = 0, MADEIRA_AUTO_FIX_LEARN = 0 (app sends no lines); server `AUTO_FIX_LEARN=off`.

## Deliberately not done
- No rule from the RAM-defaults thread (donor cap): its numbers are unproven until mem-split logs exist (retest row 53).
- Cyberpunk's old config still needs pending-prs/cyberpunk-strip-nocopy (repairs lines written before 183).
- No new rules beyond the two crash rules + jit-pool-auto: each new rule needs a line from our own logs as evidence. Next candidates are listed in REVIEW.md.
- No phone/iPad layout work: it is a plain Form section, same as Undo Get Help (works on iPhone).

## Ideas from GameNative "Optimize" (ideas only, GPL-3, no code; relayed Nov 29)
Compared with AutoTune: (1,6) game INI discovery: not needed, we only write Madeira's own per-game config. (2) offer only after one run: already so (offers come from a run's log). (3) judge a crash only on evidence: ours uses the log sign plus ending; a `killed` run (iOS memory) takes a trial out on one run, which is harsher than theirs; consider requiring a second killed run. Not changed (unproven). (4) record why a key was skipped: we log `left out ... Get Help set it` but keep no per-key reason in state; skip. (5) inline comments: our cfg has no inline comments; skip.
