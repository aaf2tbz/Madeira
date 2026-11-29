# pad-active-sync (GamepadInput.swift only; based on the 0.2.99 source, check it applies to 0.2.101)

Matrix (8BitDo Ultimate 2 Wireless, iPad17,1, iPadOS 27.2), Player ID MD-MMVN-H5, 0.2.100 and 0.2.101: pad does nothing in Madeira's menus or in
games, but works in Apple's Games app, Zenless Zone Zero and Fortnite (his words, Discord Nov 25 2:49 PM) -> Madeira side.

## Log evidence (Sentry GET-HELP-LOGS-2GS events on 0.2.100 and 0.2.101)
- `[pad] controller connected: 8BitDo Ultimate 2 Wireless (HID)`; slot 0 connected; the game: `first state query index=0: connected (host slot)`.
- No `[xinput] ml2180 app slot=0 input` line and no `ml2190 ... sticks` line in any session, no `[pad] ... (command)` line: no press or stick move ever
  reached the poll's state. The pad was connected but read as zero.
- 0.2.101's claim retry did not log at launch, so the window claim was already there: pad-claim-recheck is not his cause.

## Gap in the code
`active` (queue-owned) is set at start() from applicationState and afterwards only by willResign/didEnterBackground (false) and didBecomeActive (true).
sample() reads the pad only `if active, let pad`; with `active` false, every state is zero (and the battery/slot lines still appear, as in his log).
If start() runs while the app is .inactive and didBecomeActive already fired, `active` stays false. UNPROVEN as his cause: his log has no line
showing `active`. The patch makes the next log show it.

## Change
syncActive(): at the top of refreshControllers() (connect, disconnect, didBecomeActive, every 2 s via profileTimer) read applicationState and fix `active`
on the queue, with output/rumble active state, touch clear and timer update as setActive does. Log line only on a mismatch:
`[xinput] ml2200 the app is active but the pad poll had it off: synced (...)`.
Off switch (own line):
env.MADEIRA_XINPUT_ACTIVE_SYNC = 0

If the log shows no ml2200 line and the pad is still silent, the cause is elsewhere (next: log GameController's raw values for the pad).
Not compiled, tree-sitter parse 0 errors, not device-tested.
