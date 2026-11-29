# menu-button-log (for 183) - status: proposed, not applied, not built

Why: Elden Ring 181 run 12:56 had no floating menu button, the 12:59 run had it. The log has no line for the button, so the cause is unproven.

Change (Library.swift, LibraryFloatingItem, ~line 5129 `.onAppear { record(rect) }` / `.onDisappear { record(.zero) }`), menu button only (isMenu):
- onAppear: log `[menu-button] shown at x,y (viewport WxH) startingScreen=<0/1>`
- onDisappear: log `[menu-button] removed`
- once, 5 s after a session leaves the starting screen: log `[menu-button] state: drawn=<menuButtonRect != .zero> faded=<0/1>` 
Off switch: env.MADEIRA_MENU_BUTTON_LOG = 0 (madeira.cfg). Log only, no behaviour change.

Second review: needed before the build. Retest row: Elden Ring on iPad, grep `[menu-button]` in the log; compare a run with and without the button.
