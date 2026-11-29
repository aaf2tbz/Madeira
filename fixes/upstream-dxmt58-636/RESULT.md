# RESULT: upstream-dxmt58-636 (laptop, 2026-11-29T22:17Z; second review, independent)

## Apply: PASS on 0.2.181
- 01-dxmt-pso-archive-prompt.patch: its paths are relative to dxmt/ (`git apply --directory=dxmt`). It applies clean.
- 01-fps-stall.patch applies clean.
- The DXMT fork ports it should follow are not in my tree, so it was applied on plain 181.

## Compile
- dxmt/src/winemetal/unix/winemetal_unix.c: iOS clang ObjC syntax compile (non-ARC). The warning set is identical before and after, and there are no errors.
- Swift whole-app typecheck with fps-stall: 0 new errors (only the old Squeeze one).
- tests/host/check-pso-archive.py passes.

## Review
**dxmt58-pso-archive-prompt: PASS WITH NOTES**
- Observers are registered once (dispatch_once around madeira_arch_load).
- No deadlock: the flush never runs on madeira_arch_q, the notifications arrive on main and the expiring activity is async, and the lock holder never syncs onto the queue.
- Retain/release is balanced. Off restores UTILITY with no observers. The APIs exist (iOS 8.2+), and the names are plain strings (no UIKit symbol).
- Notes (unproven):
  - WillResignActive also fires for Control Center and the notification pull-down, giving extra small chunk files.
  - The USER_INITIATED compiles compete with game threads (watch for stutter).
  - At WillTerminate the async flush may not finish (the .tmp + rename keeps files intact).

**upstream636-fps-stall: FAIL for this tree (the code is fine; wrong order)**
- fps-overlay-vulkan-presents is NOT in 0.2.181. WiniosGL.m:287 counts only DXMT + GL presents.
- So every Vulkan game (KosmicKrisp or MoltenVK) logs STALLED on every 10 s line, plus a [stall] line after about 20 s. The pill reads STALL for the rest of the game once any DXMT/GL frame was shown.
- Ship it only with or after fps-overlay-vulkan-presents, as CHECK.md says. That branch is not on origin for me to check.
- Thread safety and the off switch (MADEIRA_FPS_STALL=0) are OK.
