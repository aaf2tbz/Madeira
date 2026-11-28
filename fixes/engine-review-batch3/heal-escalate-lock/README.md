# heal-escalate-lock (engine review E018, marker ml-erE018)

## What
The stale-pointer heal runs on the `wine-stale-heal` thread for a PE address that has exec-faulted 256 or more times. When its IAT pass rewrites nothing, an "escalation" scans the whole data of every pool image copy and rewrites every 8-byte word equal to the stale address. That scan read the mapping table and wrote pool RW memory without any lock. Meanwhile, process reclaim or a window purge (both under `ios_pool_lock`) could tombstone a copy and free its pool range in the middle of the scan. The rewrite could then land in whatever took that range next.

Now each copy is scanned under `ios_pool_lock`:
- the slot is read after the lock is taken;
- the lock is dropped between copies, so a pool allocation waits for one copy's scan at most, not the whole sweep.

The first (IAT-only) pass and the escalation's match rule are unchanged.

## Why (pristine 0.2.180)
- build/ntdll-unix/virtual_ios.c:6124-6131, the source's own comment: "it rewrites ANY 8-byte word equal to the stale VA, a small coincidental-collision risk". 6132 `if (!patched && !getenv("MADEIRA_NO_HEAL_ESCALATE"))`. The loop at 6134-6158 reads `ios_jit_mappings[i]` and writes `*p = range_target` with no lock call.
- The writers that free a copy hold only `ios_pool_lock`:
  - `ios_jit_reclaim_process` (14148) locks at 14173 and tombstones at 14192-14194 (`size = 0`, barrier, `pe_base = NULL`);
  - `ios_jit_purge_window` (15957) locks at 15961.
- Caller: signal_arm64_ios.c:758 `ios_stale_va_scanner` (its own thread) calls `ios_jit_patch_stale_pointer( va )` at 781 and holds no lock. `ios_jit_translate_addr_for_owner` (5822), `ios_heal_range_owner` and `ios_va_has_owned_copy` take no lock, so calling them under `ios_pool_lock` cannot self-deadlock. The pool lock is the innermost lock (15402: "ios_pool_lock, which never waits for virtual_mutex").
- What this does not change:
  - the collision risk of the exact-value match (by design, gated by `MADEIRA_NO_HEAL_ESCALATE`);
  - the RAM the scan touches;
  - the IAT pass at 6086-6115, which is also unlocked but only writes inside parsed import tables.
  
  I did not restrict the scan to one module: the stale value lives in some other module's .data (the comment names a winecrt0-style global), and the heal is given only the VA, not who loaded it.

## Games
DXMT titles that hit the unix-call storm, Fallout 4 included (the finding). Silent corruption from this race is inferred, not seen in any log.

## Off switch
```
env.MADEIRA_HEAL_ESCALATE_LOCK = 0
```
"0" scans without the lock, as before. It is read once, at the first escalation. `MADEIRA_NO_HEAL_ESCALATE=1` still turns the whole escalation off.

ConfigCatalog: new key env.MADEIRA_HEAL_ESCALATE_LOCK (bool, default 1, JIT pool / stale heal).

## Online
Nothing found (the finding's online check: "FEX IAT stale pointer heal", "pool image rewrite"). This is Madeira's own code.

## Credit
None.

## Test (iPad log)
No new line. The `[stale-heal] 0x... ESCALATED: rewrote N data slot(s) outside IATs` and `[stale-heal] 0x... -> ..., rewrote N slot(s)` lines are unchanged.
- What to look for: no change in heal counts, and no new hitch when an escalation coincides with image loads. A pool allocation can now wait for one copy's scan.

## Needs rebuild of
ntdll-unix. The patch also updates the fixture of tests/host/check-stale-heal-owner.py, which compiles this function and now needs `ios_pool_lock` declared.
