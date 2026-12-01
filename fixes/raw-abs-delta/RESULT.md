# RESULT: raw-abs-delta (laptop, Dec 1)

**Compile: PASS.**
- The patch applies with --fuzz=0 on the 183/184 tree too, so the 181 and 183 code is the same here.
- Whole-app Swift typecheck: 0 new errors (only Squeeze).
- The patch was taken back out after the check: it is not a 184 step.

**Review: PASS WITH NOTES, but change the default to OFF before shipping.**

## What the 183 server really does (build/wineserver/queue_ios.c queue_mouse_message ~2327-2367)
- The raw packet's delta is computed as `raw_x = x - cursor.x` for both absolute and relative moves.
- So an absolute move DOES send a raw delta. It sends none when Wine's cursor is already at that point: MOVE is cleared, and the packet only carries buttons.
- That explains the Batman log. The trackpad had already moved Wine's cursor to 574,476, so the click-sync move had nothing to send. Earlier hover/drag moves did reach the game as deltas. The game's own cursor is therefore offset from Wine's (a different start point, clamping or sensitivity); it is not stuck.
- **Home and walk works as intended.** The relative delta is not clamped before the raw packet (x = cursor + delta, then raw = x - cursor), so the game sees -30000, and then +x,y from Wine's clamped 0,0. The final absolute move then has zero delta, so it adds no extra packet.

## Findings
| # | sev | finding |
|---|---|---|
| 1 | **must-fix** | **Default ON spins the camera in 3D games.** It acts on every press through the trackpad-click-sync path whenever the program registered raw mouse, and the only guard is a hardware mouse owning motion. Raw mouse is what mouse-look games use: CS2, Megabonk and most UE/Unity shooters. In those games a touch-pad tap to fire sends a -30000 raw step and then +x,y, so the camera whips. **Make it default OFF and turn it on per game** (env.MADEIRA_RAW_ABS_DELTA = 1 in Batman's config or its recommendation). Alternatively, gate it on the program's cursor being shown or not captured, but that is harder to get right. |
| 2 | should-fix | The comment rationale ("gets no raw packet for the absolute move") is only true when the position did not change (see above). Reword it, and keep the fix: it re-syncs the game's cursor. |
| 3 | note | It assumes the game clamps its cursor at 0,0 and applies no sensitivity or acceleration to raw deltas. UE3 menus may scale raw input by mouse sensitivity, which would make the click land off target. Retest with Batman's sensitivity at default. |
| 4 | note | ClipCursor: if the game clips the cursor to a window that is not at 0,0, Wine's cursor clamps to the clip corner, so the final absolute move is not zero-delta and sends one more raw step. That is harmless for re-sync but worth knowing. |
| 5 | nit | HardwareInput.swift: the new `readsRawMouse` is inserted between hardwareOwnsRelativeMotion's doc comment and its declaration, so that comment now attaches to the wrong property. Move it above the comment. |
| 6 | note | cursorState is read from the last cursor poll; it is fine for a press. |

Not device-tested. Retest: Batman (the tap on CLICK TO START should advance), plus one raw-mouse 3D game with a touch-pad tap to confirm no camera jump (needed if the default stays ON).

## 2026-12-01T22:26Z in 184 as step 12 (default OFF)
Must-fix done: default OFF, only exactly 1 turns it on; comment reworded (finding 2); doc comment order fixed (5). Catalog entry default 0. Typecheck with 02-14: 0 new errors. Batman needs env.MADEIRA_RAW_ABS_DELTA = 1 in its config.
