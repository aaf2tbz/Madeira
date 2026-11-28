# drop-log (engine review E061, marker ml-erE061)

## What
Four small logging fixes in madeira-d3d12's draw path. None changes what is drawn.
- (a) Root constants that do not fit the 1088-byte argument slot were dropped with no line. Now the first 16 are logged (then every 1000th), with the parameter, its size and offset, the shader name and a running count.
- (b) static-cbv (opt-in, `madeira.cfg static-cbv`, default 0): when the latched tables do not fit one ring chunk, or the ring cannot grow, the draw falls back to the live heap without being counted. Now those tables are added to the existing "skipped" count on the `[static-cbv]` report line.
- (c) A draw in an attachment-less pass whose viewport area is 0 was skipped with no line. (It was counted only as an anonymous MAD_SKIP at exec_draw's begin-render line.) Now the first 16 are logged (then every 1000th) with the area and a count.
- (d) `no render encoder` was logged on every draw that failed to get an encoder, with no limit. Now it prints the first 16, then every 1000th, with a count.

## Why (pristine 0.2.180, madeira-d3d12/src/pe/madeira_d3d12.c)
- (a) 5764 `if (offsets[i] + n * 4 <= MAD_ARG_SLOT_BYTES) memcpy(dst + offsets[i], consts[i], n * 4);`: no else branch.
- (b) 5057 and 5060, in the static-cbv copy function (a madeira-bcd block, described, not quoted). Both return early without touching a counter. The other refusal in that function increments g_scbv_skipped (5041), and that counter is printed by mad_scbv_report (5089).
- (c) 4624 `if (!w || !h) return 0;` (attachment-less pass, area from the viewport, 4230). exec_draw then only does `MAD_SKIP(e)` (8651).
- (d) 4744 `if (!e->renc) { d3d12_log("[madeira-d3d12] no render encoder\n"); return 0; }`.

## Games
Subnautica 2 (UE5) and RE Engine titles (RE4, RE Village), and any game with large root signatures: **inferred, unproven.** The logs I could check have 0 `no render encoder` lines (for example /mnt/project-files/games/subnautica-2/logs/cameron-wave13-nov7-swap-donor.txt). The dropped constants are silent today, so no log can show them yet. This patch makes them visible.

## Off switch
```
env.MADEIRA_D3D12_DROP_LOG = 0
```
"0" gives the old behaviour: no new lines, no new counts, and `no render encoder` on every failure. Unset, "1" or any other value gives the new behaviour. The value is read once and cached.

ConfigCatalog: new env key MADEIRA_D3D12_DROP_LOG (default on). The build thread needs to regenerate the catalog.

## Online
Nothing found. The review's online check searched "vkd3d-proton root constants dropped" and "dxmt". This code is Madeira-local.

## Credit
None (own code).

## Test (iPad log)
- `[madeira-d3d12] ml-erE061 root constants of parameter P (N dwords at byte B) do not fit the 1088-byte argument slot; dropped for '<vs>' (k so far)`. Any such line is a real bug to follow up: wrong constants that look like shader bugs.
- `[madeira-d3d12] ml-erE061 attachment-less draw skipped: the viewport gives a WxH area (k so far)`.
- `[madeira-d3d12] no render encoder (k so far)`: at most 16 lines, then one per 1000.
- With static-cbv on, the `[static-cbv]` report's skipped count can rise.

## Needs rebuild of
madeira-d3d12
