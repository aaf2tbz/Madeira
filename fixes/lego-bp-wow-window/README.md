# lego-bp-wow-window (for 183; laptop, 2026-11-30T01:57Z)

LEGO Star Wars TCS started from INSIDE Steam Big Picture (0.2.182) fails `[Wine child] BOOT FAILED at stage 'guest-window-reserve' 0xc0000017` (0x54F). The same game works from the Library. Per 01:45Z, the fix is scoped to the Big Picture session.

**Apply after big-picture-64bit** (it bumps the list v7 → v8): first steam-big-picture-64bit.patch + big-picture-64bit-test.patch (fixes/big-picture-64bit on fix/laptop-chat), then lego-bp-wow-window.patch (patch -p1 at the root). Checked on 182 (181 + the 7 delta steps): all three apply at fuzz 0.

## Cause (proven in code; the device log line to confirm it is below)
- ml2030 `ios_wow_pressure_tick` (virtual_ios.c ~16689, every 5th warmer cycle) runs when band free space drops under 256 MB. It reclaims dead windows, which hands an exited 32-bit process's window back to its placeholder (`ph->adopted = 0`, :13071). Then it drops every unadopted placeholder (:16723) and `remove_reserved_area` munmaps the 4 GB (:16733 → :15709). It is the only path that drops a placeholder.
- With env.MADEIRA_SC_PA_POOLS = 2 (Big Picture v7), the band is [0x7100000000, 0x73ffff0000): two slots. 0x71 was already taken at boot, and the PartitionAlloc pools (jumbo#4/#5) cover every spill slot. So the session's one placeholder at 0x72 is the only possible 32-bit window. Once it is handed back, any allocation can land in the hole (the 16 KB RW page at its base), and every later 32-bit program (the game, SteamService.exe) is refused.
- Look for `[wow-window] ml2030 band free ... idle placeholder B=0x7200000000..0x7300000000 handed back to the kernel` between the 2nd SteamService exit and the first failure. That line would prove it.

## Change
- virtual_ios.c `ios_wow_pressure_tick`: with **env.MADEIRA_WOW_PLACEHOLDER_KEEP = 1** the last idle placeholder is kept, and every other idle one is still released. **Off by default** (unset/0 = 0.2.181 behaviour), because the 2026-10-28 sessions ml2030 was written for (a Dock 64-bit game holding one placeholder; a 32-bit helper's window) need that one released.
  - Log: `[wow-window] ml2030 band free N MB (under T MB): kept the last idle placeholder B=.. (MADEIRA_WOW_PLACEHOLDER_KEEP=1)` (at most 4 lines).
- GameRecommendations.swift: Steam Big Picture list **v8** adds `env.MADEIRA_WOW_PLACEHOLDER_KEEP = 1`. The Library path is unchanged.
- tests/host/check-game-recommendations.py: Big Picture pin v8 plus the new line.
- Off: delete the line from Big Picture's config.

## Checked
- virtual_ios.c iOS clang syntax compile on 182 + this patch: 42 warnings = baseline, 0 errors.
- Swift whole-app typecheck: 0 new errors.
- check-game-recommendations.py: PASS.
- Not device-tested.
