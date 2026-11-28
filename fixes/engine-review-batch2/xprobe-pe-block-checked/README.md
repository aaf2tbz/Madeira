# xprobe-pe-block-checked (engine review E007, marker ml-erE007)

## What
madeira-d3d12 gives the xprobe (the 250 ms [xp] counter thread) the address of its counter block. That block is a static inside madeira_d3d12.dll in one Windows pseudo-process. Until now the xprobe:
- copied it with a plain `memcpy` (the only unchecked guest read in the probe);
- while the fps governor was armed, wrote the cap into it;
- never forgot the address when that process ended.

This patch:
- remembers which process (PEB) published the block;
- copies it with the checked `ios_ts_read` (`vm_read_overwrite`, which fails instead of faulting), and drops the address if it can no longer be read;
- drops the address and the role table when the publishing process exits. Both exit paths are covered: `process_exit_wrapper` and storm-end.

So a dead block is not read, not written, and no longer keeps DXMT's own cap pacing switched off for the rest of the session.

## Why (0.2.180, read)
- `dxmt/src/winemetal/unix/winemetal_unix.c:8351`: `ios_xp_pe_len = a->len; ios_xp_pe_block = a->ptr;` is the only writer (grep).
- `madeira-d3d12/src/pe/madeira_d3d12.c:674` publishes `&g_xp`, a static, once per process (`if (!g_xp.magic)`).
- `build/ntdll-unix/server_ios.c:3544`: `memcpy( &pe, (void *)(uintptr_t)ios_xp_pe_block, sizeof(pe) );`. All other xprobe reads use `ios_ts_read` (:946-950).
- `server_ios.c:3561-3568`, a madeira-bcd block (described, not quoted): it reads the cap counter through the same pointer and writes the current cap into it.
- `server_ios.c:3110`: DXMT's cap pacing returns early while `ios_xp_pe_block` is non-zero.
- Nothing ever clears these. The exit paths (`server_ios.c:410-452` storm-end, `:6438-6490` process_exit_wrapper) release sockets, fd caches, JIT pool copies and so on, but not this.
- The xprobe runs by default (`server_ios.c:7796`, `probes >= 1`).
- The role table (`ios_xp_roles`, :2025) is filled only by madeira-d3d12 (`madeira_d3d12.c:676`, op 4). While it is non-empty, the ml1131c "busiest process" fallback stays off (:2103, :3528).

## Change
- `server_ios.c`:
  - `ios_xp_pe_owner`, plus `ios_xp_pe_publish(ptr, len)`, which records `ios_jit_current_peb()` with the block. It runs on the publishing thread (MadeiraCtl op 5).
  - `ios_xp_pe_forget(peb)`, called at the top of both exit paths. If that PEB is the owner, it clears the block (CAS) and resets `ios_xp_nroles` under its lock.
  - The xprobe copy uses `ios_ts_read`. On failure it zeroes `pe` and CAS-clears the block, so the bcd block's pointer is NULL in that pass.
  - The bcd block itself is not edited.
- `winemetal_unix.c` op 5 calls `ios_xp_pe_publish` instead of writing the two globals.
- Residual race, accepted: the xprobe computes the write pointer just before the owner's exit clears it. The window is microseconds every 250 ms, and the exit path clears before anything is released.

## Games
- The finding lists CS2, Cyberpunk 2077, Subnautica 2 and Resident Evil (if they run through madeira-d3d12), and D3D12 launches from the Steam Dock where the session outlives the D3D12 process.
- **Unproven**: no crash log names this. The crash is inferred from the code.
- A second effect is likely in any session where a D3D12 process ends and a DXMT (D3D11) game then runs with an fps cap: today DXMT never paces (:3110). This is inferred.

## Off switch
```
env.MADEIRA_XP_PE_SAFE = 0
```
- 0 = old behaviour: plain memcpy, and nothing is forgotten on exit. The owner is still recorded, but unused.
- 1, unset or anything else = the default, the new behaviour.
- The key is read once (static in `ios_xp_pe_safe()`).

**ConfigCatalog:** new key `env.MADEIRA_XP_PE_SAFE` (default 1; 0 = old unchecked xprobe copy of madeira-d3d12's counter block), source `build/ntdll-unix/server_ios.c`.

## Online
Not applicable (Madeira-only code). Nothing found.

## Credit
None.

## Test (iPad log)
- Run a D3D12 title through madeira-d3d12, quit it while the session stays up, then start another game. On the exit the log must show `[xp] ml-erE007 counter block 0x... of peb 0x... dropped: its process ended`.
- After it, the `[xp]` lines go on, without D3D12 counters. The `[xp-api] ml1131c no D3D12 role threads ...` fallback line may appear.
- With `env.MADEIRA_FPS_CAP` set, a later D3D11 game is paced again.
- `[xp] ml-erE007 counter block ... unreadable: dropped` means the block went away without an exit notice. Report that.

## Needs rebuild of
**ntdll-unix and DXMT (winemetal unix side) together**: winemetal now calls `ios_xp_pe_publish`, which exists only in the patched ntdll. An old ntdll with the new winemetal would fail to resolve the symbol. The new ntdll with the old winemetal still works, but nothing is forgotten on exit.
