# stuck-store-own-loop (engine review 2026-11-28, E093, marker ml-erE093)

## What
The ml1292 stuck-store check finishes a store that is stuck across a 16 KB page. Without it, that thread can stay in the kernel for good. Until now the check ran only inside the thread sampler, so any setting that stopped the sampler also stopped this fix:
- `MADEIRA_PROBES=0`;
- `MADEIRA_PROBES=light`;
- `MADEIRA_LEAN_DIAG=1`, which ships in the Horizon Forbidden West and Ratchet & Clank recommendations.

After this patch the check runs on its own small loop (every 100 ms, the same cadence) in exactly the sessions where the sampler does not run it. Otherwise nothing changes: with the default probes and no lean-diag, the sampler still runs the check as before and no extra thread starts. `MADEIRA_STUCK_CHECK=0` still turns the check off everywhere.

## Why (evidence, 0.2.180 pristine)
- **What the check is:** it is a fix, not a diagnostic. build/ntdll-unix/server_ios.c:3936-3957 is the ml1288/ml1292 comment: "the store is completed from here a page at a time ... pc moved past it, and the thread resumed". The Ori and the Will of the Wisps case is described there.
- **The check is skipped under lean-diag:** server_ios.c:4124 `if (stuck_check && !ios_lean_diag) ios_stuck_store_check();` (inside ios_thread_sampler_main, :4109).
- **The sampler starts only at full probes:** server_ios.c:7795 `if (probes >= 2) dispatch_async(... ios_thread_sampler_main(); });`. Here `probes` is 0 for "0" and 1 for "light" (:7780).
- **The lean-diag comment above `ios_lean_diag` does not mention this check.** That comment is BCD-derived (server_ios.c:3924-3933), so it is described here, not quoted. The catalog note does not mention it either (app/Madeira/ConfigCatalog.generated.swift:242).
- **Shipped configs set lean-diag:** app/Madeira/GameRecommendations.swift:980 (inside `horizonForbiddenWest`, :951) and :1037 (inside `ratchetClankRiftApart`, :1011) each have `env.MADEIRA_LEAN_DIAG = 1`.
- **Batch 1 left this file alone on purpose.** The batch 1 diag-quiet-defaults README says: "server_ios.c is not touched ... Running it independently of LEAN_DIAG (part10's own fix idea) is a separate change, not made here." This folder is that separate change.
- **The cost is low.** A check only suspends a thread that is RUNNING and spent 60 % or more of the interval in the kernel (server_ios.c:4053-4060). Otherwise it makes two thread_info calls per thread.

## Games
- Horizon Forbidden West and Ratchet & Clank: Rift Apart under their recommended configs (lean-diag).
- Anyone who sets `MADEIRA_PROBES=0` or `light` for timing runs.
- The symptom it prevents is a thread at 100 % kernel time at one store, i.e. a hang. *Unproven* for these games: no logged hang was tied to it. The fix itself is proven only for Ori (per the ml1292 comment).

## Off switch
To tie the check to the thread sampler again (the old behaviour):
```
env.MADEIRA_STUCK_OWN_LOOP = 0
```
- Read once, when the probes are armed (inside the `ios_ts_armed` once-only block).
- Only "0" restores the old behaviour. Unset or any other value means the new behaviour.
- To turn the check off completely (unchanged):
```
env.MADEIRA_STUCK_CHECK = 0
```

**ConfigCatalog:** this adds a new key, `env.MADEIRA_STUCK_OWN_LOOP`.
- Suggested note: "ml-erE093: 0 ties the ml1292 stuck-store check to the thread sampler again, so MADEIRA_PROBES=0/light and MADEIRA_LEAN_DIAG=1 turn it off. Default: the check runs on its own 100 ms loop when the sampler does not run it."
- It would help to add to the LEAN_DIAG and PROBES notes: "the stuck-store check keeps running".
- The build thread regenerates the catalog.

## Online
- Nothing found for this iOS symptom: a store across a page that the kernel retries forever.
- The closest match is an unrelated Linux arm64 thread about uaccess fault retries at page boundaries: https://lore.kernel.org/lkml/20210707125003.GA24397@arm.com/.
- FEX-Emu and WineHQ (GitHub): nothing found. gitlab.freedesktop.org is blocked.

## Credit
None.

## Test (iPad log)
- **Horizon (lean-diag recommendation):**
  - `[stuck-store] ml-erE093 own 100 ms loop (the thread sampler does not run the check in this session)` appears once, after the `[lean-diag]` line.
  - Any `[stuck-store] ml1292 tid=...` lines now also appear under lean-diag.
- **With `env.MADEIRA_PROBES = 0`:** the same ml-erE093 line appears.
- **With the default probes and no lean-diag:** no ml-erE093 line (the sampler runs the check, as before).
- **With `env.MADEIRA_STUCK_OWN_LOOP = 0` or `env.MADEIRA_STUCK_CHECK = 0`:** no ml-erE093 line.

## Needs rebuild of
ntdll-unix (build/ntdll-unix/server_ios.c). The app needs a rebuild only for the regenerated catalog.

## Overlap with pending-prs
- Other patches touch server_ios.c, at lines away from these hunks (4106 and 7795):
  - batch 1 slot-reuse: hunks at 403-6469;
  - batch 2 diag-log-limits: 35-94 and 4339-4364;
  - batch 2 xprobe-pe-block-checked: 406-3541, 6444 and 8347.
- The patch applies on pristine (no offset) and on the batch 1+2 tree `all2/build/ntdll-unix/server_ios.c` (offsets +80 / +175, no fuzz).
- Older pending folders that touch server_ios.c (bo3-ring-*, io-stuck, cpu-identity, etc.) are already merged or touch other code. None changes ios_thread_sampler_main or the probes arm block (`+++` headers checked; not re-applied one by one).
