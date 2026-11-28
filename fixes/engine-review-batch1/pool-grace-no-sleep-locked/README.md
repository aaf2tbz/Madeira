# pool-grace-no-sleep-locked (engine review item 5, marker ml-er5)

## What
The JIT pool allocator can wait up to 4 s (40 x 100 ms) for a freed range's reuse grace to run out,
in up to two places in one call. It drops its own `ios_pool_lock` while it sleeps, but not
`virtual_mutex`, and the image/anon-RWX pool copies in `mprotect_exec` call it with virtual_mutex held.
So every other thread that needs to allocate, protect or take a fault stalls for that time.

This patch: when the caller holds virtual_mutex, each wait is capped at 2 x 100 ms (200 ms). After
that the request falls back exactly as the code already does when the grace has not passed (big
slot: "normal placement"; freelist: bump). The grace itself is never shortened: no range is handed
out before its grace is over. One exception keeps the full wait: a "bump short" request, where the
only fallback is failing the load (see Remaining risk).

How "virtual_mutex is held" is known: a thread-local counter `ios_pool_under_vmutex`, raised only
by a new wrapper `ios_pool_alloc_range_vm()` that the five pool calls inside `mprotect_exec` now
use. Other callers keep the old wait.

## Why (evidence, 0.2.180 line numbers)
- The two waits in `ios_pool_alloc_range_ex` (virtual_ios.c:3055):
  - big-image slot reuse grace, a madeira-bcd block, :3094-3111: loops while the slot's free time is
    inside IOS_POOL_REUSE_GRACE_SEC, at most 40 rounds, sleeping 100 ms with only ios_pool_lock
    released (sleep at :3104). Not quoted (BCD-derived); the patch only replaces its loop bound.
  - freelist grace (ml1052, extended by madeira-bcd to "bump short" requests, :3086-3092, :3127-3131),
    :3132-3155: `if (ready || !pending || waited >= 40) break;` (:3145) then `nanosleep( &ts, NULL )` at :3147.
- IOS_POOL_REUSE_GRACE_SEC is 3 (:596).
- Caller with virtual_mutex held: `mprotect_exec` (:20151) calls `ios_pool_alloc_range(...)` at
  :21172 and :21178 (anon RWX) and `ios_pool_alloc_range_tagged(...)` at :21466, :21469, :21475 (image).
  :19542: "virtual_mutex is held by every caller that can reach here (mprotect_range from set_vprot,
  and the map_image section loop)". mprotect_exec's callers: mprotect_range_raw :22498/:22503,
  map_image_into_view :28711, virtual_map_image :29109 (after its server_enter_uninterrupted_section at :29034).
- Every caller of the allocator checked:
  - :3634 `ios_pool_alloc_range_tagged` (wrapper: callers below) and :3656 `ios_pool_alloc_range`.
  - :3784 `ios_pool_take_freed_for_tail`, called at :37418 inside NtAllocateVirtualMemoryEx (:37020);
    no virtual_mutex taken in that function before it (lock sites listed by grep: none between :33638
    and :38059). pool_limit 0, so only the freelist wait for >= 32 MB. Not held: unchanged.
  - :19328/:19329 `ios_share_probe`, run from a scratch thread (:19486-19494). Not held: unchanged.
  - :22290 `ios_jit_copy_module_for_child`, called from loader_ios.c:4152 in wine_ios_child_main
    (loader_ios.c:3797). Not held: unchanged.
  - mprotect_exec :21172/:21178/:21466/:21469/:21475: held -> now `ios_pool_alloc_range_vm`.
  If one of mprotect_exec's paths ever runs without the lock, the only effect is the shorter wait
  (placement falls back), never a correctness change.
- Engine review part2-virtual-a.md finding 1 (checked by the coordinator): worst case about 8 s per image load.

## What the grace protects, and the risk that remains
- The grace (3 s, :596) keeps a freed range from being reused while the previous owner's laggard
  exit threads might still run code in it; the post-grace sweep comment at :3165-3170 says the same
  ("so laggard exit threads never execute a purged page"). This patch never hands a range out early,
  so that protection is unchanged.
- The waits exist to *reuse* space instead of burning fresh pool head (ml1052 comment :3078-3085:
  a launcher generation then the real process mapping the same 117 MB image cost 234 MB of head) and,
  for the big-image slot, because "a restarted SocialClubHelper.exe asks again within it" (:3094-3096).
- Remaining risk with the cap (under virtual_mutex only):
  - A big image that arrives inside the slot's grace (restarted SocialClubHelper, launcher -> game
    handoff with the same exe) now takes normal placement: more head used, so the head high-water mark
    rises and the JIT code tail can be refused earlier (TAIL REFUSED, ml1039 comment :3760-3771). In a
    session that was already near the limit this can turn into a later EXHAUSTED. Inferred, unproven.
  - A >= 32 MB request that the bump can still serve now bumps instead of reusing a range 0.2-3 s from
    the end of its grace: same head-pressure risk.
  - "Bump short" requests (only a freed range can serve them) still wait the full 4 s under the lock,
    because without the wait they fail EXHAUSTED (the GTA build 364 case in the madeira-bcd comment at
    :3086-3092). That stall remains; removing it needs the retry-outside-the-lock idea from part2
    (fix idea a/b), which is larger.
  - Worst case under the lock is now 200 ms (big slot) + 200 ms (freelist), or 200 ms + 4 s for a
    bump-short request, instead of 8 s.

## Games
Inferred, unproven (no stall measured): launcher -> game handoffs and big (>= 32 MB) images loaded
soon after another process freed one: Cyberpunk via GOG/REDlauncher, Witcher 3, GTA V / RDR2 via the
Rockstar launcher (SocialClubHelper restarts), Battle.net, libcef hosts (part2 finding 1).

## Off switch
```
env.MADEIRA_POOL_GRACE_SKIP_LOCKED = 0
```
"0" (exactly) restores the old full 4 s wait everywhere. Unset, "1" or any other value = new behaviour
(capped wait under virtual_mutex). Read once and cached (ios_pool_grace_steps).

## ConfigCatalog
New env key MADEIRA_POOL_GRACE_SKIP_LOCKED (unset or 1 = capped wait under virtual_mutex, new default; 0 = old full 4 s wait everywhere). The build thread regenerates the catalog.

## Online
Nothing found for this symptom (searched WineHQ lists for sleeping under virtual_mutex; only the
unrelated winepulse "sleeping while pthreads mutex held" bug 47458:
https://list.winehq.org/hyperkitty/list/wine-bugs@list.winehq.org/thread/7UOKWR6TT3QDC6OVQLYG6DGJMQXXOFWN/ ).

## Credit
None (own code).

## Test (log on the iPad/iPhone)
- `[pool-grace] ml-er5 virtual_mutex held: a reuse-grace wait is capped at 200 ms ...` (first 8 times).
- The existing `[pool-big] madeira-bcd waited N00 ms ...` and `[jit-pool] ml1052 waited N00 ms ...`
  lines should show N <= 2 when the line above appears; `[pool-wait] bump short: waited ...` may
  still show up to 4000 ms.
- Check for new `[jit-pool] EXHAUSTED` or `TAIL REFUSED` lines in launcher -> game runs compared with
  0.2.180 (the remaining risk). A/B with `env.MADEIRA_POOL_GRACE_SKIP_LOCKED = 0`.

## Needs rebuild of
ntdll-unix
