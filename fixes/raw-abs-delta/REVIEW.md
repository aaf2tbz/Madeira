# REVIEW raw-abs-delta
Status: written, awaiting second review. Not compiled.
Checks for reviewer: Swift compiles (`HardwareInput.shared.readsRawMouse` uses private `cursorState` from inside the class, OK); off switch read per press; `hardwareOwnsRelativeMotion` guard keeps CS2-style mouse-look untouched; relative posts go through postSurfacePointer (map drops them under hardware relative); no AGPL code; no bypass.
