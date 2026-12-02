# Retest on 185 (iPad driver, after the 184 sweep)
1. HL2, CS2, Zomboid menus: trackpad tap, two-finger right click. Try ALL inputs (touch tap, trackpad move+click, held press, keyboard, controller) before "stuck"; log which worked.
2. Stardew as control. 3. Log lines: "[tap-premove] move first, press after 80 ms", "[input-queue] ring full".
4. Depth + screenshot vs Known good. Off: env.MADEIRA_POINTER_PREMOVE = 0, MADEIRA_QUEUE_KEEP_UPS=0.
5. Cameron's own finger tap test on HL2/CS2 menu is wanted (decides whether the PC driver is at fault).
