# RESULT: dinput-auto-sticky (laptop, 2026-11-29T22:43Z; second review, independent of the writer)

## Apply: PASS
orig/joystick_ios.c is byte-identical to wine/dlls/dinput/joystick_ios.c in 0.2.181. The diff uses orig/ and files/ basenames, so apply it as wine/dlls/dinput/joystick_ios.c, or copy files/joystick_ios.c.

## Compile: PASS
wine/dlls/dinput/joystick_ios.c with llvm-mingw for x86_64, arm64ec and i686: OK, 0 warnings before and after.

## Review: PASS WITH NOTES
1. The fix is right. The hide path now does load, then `cur == 0 → FALSE`, then CAS cur→1, and a CAS that fails because another thread stored 0 returns FALSE. So a late "hidden" can no longer overwrite "shown".
2. The shown path (hide = 0) still uses the plain exchange, so "shown" always wins. That is the intended rule.
3. If B's CAS wins first (it returns TRUE) and A then stores 0, B's caller saw "hidden" once and later calls see "shown". That is acceptable: the rule only protects a GUID the app already got from a "shown" answer.
4. Nit: when cur == -1 and the CAS fails because another thread already stored 1, both threads print the "hidden" ERR line, giving one duplicate log line. Cosmetic; it could log only when the CAS succeeds.
5. No new switch is needed: MADEIRA_DINPUT_PAD = 0 / 1 is checked first (`if (off != 2) return off;`).
Unproven in a log (the race is narrow), as the README says.
