# pad-claim-recheck (based on 0.2.100 = 0.2.99 + stock-apple-stage4)

Matrix (8BitDo Ultimate 2 Wireless, iPad17,1, iPadOS 27.2), 0.2.100 og: "lost all connectivity to my controller, menus
don't respond, the keyboard comes up every time I move the left stick". Player ID MD-MMVN-H5.

## What the log shows (Sentry GET-HELP-LOGS-2GT attachment madeira-logs.zip) and what it does not
- `[pad] controller connected: 8BitDo Ultimate 2 Wireless (HID)` at 21:06:22 and `[xinput] ml2170 slot=0 battery`: iOS and Madeira see the pad.
- The log is one app session (opened 21:06:21, 77 s) and the player used touch to start Coromon. No `[pad] ... (command)` line, no
  `[xinput] ml2190 ... sticks` line, no `ml2180` line: no pad input reached Madeira in those 77 s. That does NOT prove it was pressed; the
  earlier session (where the keyboard opened) is not in the file. CAUSE UNPROVEN.
- The 0.2.100 change that touches focus is pad-focus-hold (stock-apple-stage4). Its holder never engaged in this log: no
  `[pad-highlight] system focus held off the rows` line (it holds only once the highlight has been shown by a pad press). Not shown to be the cause.
- Other 0.2.96-0.2.100 patches (lock-slow-retry, tap-click-hold, trackpad-click-sync, ptr-origin, direct-relative-touch) contain no GameController,
  focus or first-responder code (grep).

## The code hole this closes
PadHighlight.start() calls installTouchWatch() once at launch. It needs a key window; with none yet it returns and is only tried again in show(),
which runs on the first pad command. A missing claim (GamepadEventClaim, GCEventInteraction on the window) means iPadOS keeps the stick for its
own focus (it walks to a text field and the keyboard opens) and no command ever arrives to retry. The SwiftUI root claim (MadeiraApp
ClaimGamepadEvents) is a second claim; whether it covers this case on iPadOS 27.2 is unproven.

## Change (PadHighlight.swift only)
watchClaim()/claimWindow(): retry every 0.5 s (max 40) until a key window exists, claim it, and claim again when a scene activates or a
controller connects (install is a no-op when the claim is there). Log lines: `[pad-claim] no key window at ...`, `[pad-claim] claimed controller events on the key window`.
Off switch (own line):
env.MADEIRA_PAD_CLAIM_RECHECK = 0

Not compiled (no Swift toolchain here); tree-sitter parse: 0 errors, same as before. Not device-tested.
Next log decides: ask Matrix for a log taken right after pressing A and the stick for 10 s in the library
(look for `[pad] ... (command)` and `ml2190` lines, and `[pad-claim]`).
