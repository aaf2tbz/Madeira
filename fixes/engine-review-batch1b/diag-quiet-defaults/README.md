# diag-quiet-defaults (engine review 2026-11-28, item 10, marker ml-er10)

## What
Three diagnostic defaults change: one log line becomes visible in player logs, and two costly checks run less or not at all:
1. **[tls-probe] clear lines go through `dprintf(2, ...)`.** They used `ERR`, the err:virtual channel. Player logs now show them, like `[kusd-fill]`. MADEIRA_TLS_PROBE is unchanged.
2. **The pool warmer's lean diagnostics are on by default once the footprint is 2400 MB or more,** the same threshold at which the warmer already moves to its 250 ms cadence. With `MADEIRA_LEAN_DIAG` unset, `ios_lean_diag_virtual()` now returns 1 while `ios_last_footprint_mb >= 2400`. At that footprint:
   - the zone check, the CoreAnimation vm_allocate replay and the .text max_prot sweep run every 30 cycles;
   - `ios_warmer_sweep_cycles()` returns 300, so the [phys-map] walk and the slot/window inventory run every 300 cycles.
   Below 2400 MB nothing changes.
   - `MADEIRA_LEAN_DIAG = 1` keeps its meaning (lean at any footprint), and `MADEIRA_WARMER_SWEEP_CYCLES` still wins.
   - **server_ios.c is not touched.** Its samplers, and the ml1292 stuck-store check that its own `ios_lean_diag` turns off, stay as they were. This keeps that fix out of the new default (see Why).
   - mprotect_exec's ERR thinning is decided once when the warmer starts (`ios_lean_mprotect_on`), at a low footprint, so it is unchanged in auto mode.
3. **madeira-d3d12 `ind-probe` defaults to 0.** `ind-probe = 1` in madeira.cfg turns it on.

Two test and catalog files change with it:
- tests/host/check-lean-diag.py gains four auto-mode cases.
- build/tools/gen-config-catalog.py gets the new ind-probe default and note, and the new LEAN_DIAG note.

## Why (evidence, 0.2.180 pristine)
- **The tls-probe line is hidden in player builds.**
  - virtual_ios.c:31283 `ERR( "[tls-probe] clear index=%u (%s) by tid=%04x: ..."`.
  - WineProcessBridge.m:2178 always runs `setenv("MADEIRA_QUIET", "1", 1);`.
  - The file's own comments say err:virtual is swallowed by MADEIRA_QUIET: virtual_ios.c:20282 "ERR() output is swallowed by MADEIRA_QUIET", :31659 "THIS LINE USED TO BE AN ERR(), WHICH MADEIRA_QUIET SWALLOWS", and :35338 "err:virtual: appears ZERO times in the logs".
  - Note: the bridge's own comment above :2178 says "ERR-level and boot logging are untouched". The engine comments above, which are based on logs, say otherwise.
  - `[kusd-fill]` already uses dprintf (:31537). Source: part3b-virtual-rest.md, RISKY-DEFAULT "The Raft TLS probe".
- **The warmer runs its heavy checks every 2 s, and every 250 ms in big games** (part2-virtual-a.md finding 2, checked there).
  - The cadence switch: virtual_ios.c:1654 `usleep( (ios_fast_footprint || ios_last_footprint_mb >= 2400) ? 250000 : 2000000 )`.
  - The zone check that runs each cycle without lean: virtual_ios.c:1375.
  - The CoreAnimation replay: :1324. The .text sweep: :1222. The sweep period: :1096.
  - Only Horizon Forbidden West and Ratchet & Clank set `env.MADEIRA_LEAN_DIAG = 1` (GameRecommendations.swift:980, :1037).
- **Why the stuck-store fix is left out (part10-leftovers.md finding 5).** It says LEAN_DIAG also disables the ml1292 stuck-store fix: server_ios.c:4124 `if (stuck_check && !ios_lean_diag) ios_stuck_store_check();`, and the sampler starts only `if (probes >= 2)` (:7795). server_ios.c keeps its own `ios_lean_diag` (:3934). This patch changes only virtual_ios.c's `ios_lean_diag_virtual` and `ios_warmer_sweep_cycles`, so the stuck-store check is not tied to the new default. Running it independently of LEAN_DIAG (part10's own fix idea) is a separate change, not made here.
- **ind-probe costs a render pass split.** madeira_d3d12.c:9649 `if (on < 0) on = (int)mad_cfg_int_pe("ind-probe", 1);`. Then :9672-9674 ends the render pass and opens a compute encoder (part8b-d3d12-encoder.md). RDR2's lists already set `ind-probe = 0` (GameRecommendations.swift:191, :262).

## Games
- **[tls-probe]:** Raft (the 0xC0000005 at about 41 s; the probe exists for it). The Raft retest can now see the clear lines without turning QUIET off. *Inferred:* no Raft log was opened for this patch.
- **Lean warmer at 2400 MB or more:** Cyberpunk 2077, Subnautica 2, GTA V, Fallout 4, The Witcher 3, which are big-footprint games without the switch. The cost of the probes is *inferred*: no measurement in the review.
- **ind-probe:** ExecuteIndirect titles (Cyberpunk, RE4, RE Village, Subnautica 2, Elden Ring; part8b). The bandwidth cost on tile GPUs is *inferred*.

## Off switch
To restore the full warmer diagnostics at any footprint:
```
env.MADEIRA_LEAN_DIAG = 0
```
To turn the ExecuteIndirect probe back on:
```
ind-probe = 1
```
- The tls-probe change is logging only. `env.MADEIRA_TLS_PROBE = 0` (existing) still turns the probe off.
- MADEIRA_LEAN_DIAG is read once (cached). Any non-"0" value still means lean, as before. Only "unset" changes meaning.
- **ConfigCatalog:** no new key. The catalog sources were updated in build/tools/gen-config-catalog.py, and the build thread regenerates ConfigCatalog.generated.swift:
  - ind-probe: default "0", new note.
  - LEAN_DIAG: note now describes unset = auto from 2400 MB.
  - The LEAN_DIAG row stays `kind: bool, default "0"`. In the editor, "unset" shows as off. Picking off writes "0", which now means full diagnostics at any footprint. That is the intended off switch, but the toggle cannot show "auto".

## Online
- Apple's malloc.c shows that `malloc_zone_check` walks the zones under their locks: https://opensource.apple.com/source/Libc/Libc-763.13/gen/malloc.c.auto.html (cited in part2).
- FEX-Emu, WineHQ, DXMT, gamesir-labs/dxmt: nothing found for these Madeira-only diagnostics (GitHub only; gitlab.freedesktop.org is blocked).

## Credit
None.

## Test (iPad log)
- **Raft:** `[tls-probe] clear index=... by tid=...` lines now appear in a normal (QUIET) log.
- **A game above 2400 MB:**
  - `[lean-diag] zone-check passed at cycle=N in X ms` lines appear (at most 60);
  - `[phys-map]` and `[holes<64G]` come about every 300 cycles instead of every 30;
  - `[zone-check] armed and PASSING` still appears once at the start.
- **With `env.MADEIRA_LEAN_DIAG = 0`:** the old cadence at any footprint.
- **D3D12:** no `[probe] ... first record:` lines unless `ind-probe = 1`.

## Needs rebuild of
ntdll-unix (virtual_ios.c), madeira-d3d12 (madeira_d3d12.c), and the app only for the regenerated catalog text.

## Overlap with pending-prs
- **raft-tls-probe-clear-dprintf** (README only, **no patch file**) describes exactly change 1. This folder carries it as code, so that folder can be dropped or marked superseded. Do not apply both by hand.
- **raft-tls-probe / -2** contain the original `ERR( "[tls-probe] clear ...` line as an added line. They are already in 0.2.180 (5-6 FAILED hunks on pristine, the same with this patch).
- **indirect-draw-timing** touches madeira_d3d12.c elsewhere (6906-9147). It already fails 7 hunks on pristine, and fails the same with this patch.
- **pool-grace-no-sleep-locked (ml-er5)** and **slot-reuse (ml-er3)** stack on top cleanly.
