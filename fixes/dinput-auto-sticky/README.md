# dinput-auto-sticky (Nov 29) — a late "hidden" answer cannot undo "shown"

Online: nothing new needed; this is a review finding (second-review-api-2026-11-28.md, item 10 "dinput-auto race") on our own file, wine/dlls/dinput/joystick_ios.c (0.2.180). Reviewed the code only.

Problem (code reading, UNPROVEN in a log): ios_dinput_pad_disabled() promises "once shown, stay shown". The load of last_auto and the later exchange are not one step. If thread A answers "shown" (last_auto = 0) while thread B has already passed the load and then sees XInput loaded, B's exchange writes 1 over A's 0: the joystick that was just shown is hidden again, and an app holding its GUID can fail CreateDevice. Needs two threads in the DirectInput enumeration at the moment an XInput DLL loads: narrow.
Fix: when the answer is "hidden", only replace a state that is not "shown". The "shown" path is unchanged. Off switch: none needed (the existing MADEIRA_DINPUT_PAD = 0 / 1 override still wins before this code); behaviour is identical when nothing races.
Files: files/joystick_ios.c (full 0.2.180 file), orig/ (same file before), dinput-auto-sticky.diff.
NOT compiled (Wine file, no Wine toolchain here), NOT device-tested; fresh review: pending (laptop).
