# unmap-trim-braces (engine review E028, marker ml-erE028)

## What
`unmap_extra_space` trims the tail of an over-sized anonymous mapping. The `if (total_size > wanted_size)` had no braces, so it guarded only the log call, and the `munmap` of the tail ran every time. The patch adds the braces, so the tail is unmapped only when there is a tail.

## Why (pristine 0.2.180 build/ntdll-unix/virtual_ios.c)
- 23006-23008:
  ```
  if (total_size > wanted_size)
      ios_pool_va_warn( "munmap", (char *)ptr + wanted_size, total_size - wanted_size );
      munmap( (char *)ptr + wanted_size, total_size - wanted_size );
  ```
- The only caller is map_view's anon path, 24239: `ptr = unmap_extra_space( ptr, view_size, host_size, align_mask );`.
- With total == wanted the call was `munmap(ptr + wanted, 0)`. That changes nothing (Darwin either rejects a zero length or ignores it), but the call is made. With total < wanted the size would wrap to a huge value. No caller passes that (inferred: view_size is host_size plus the alignment pad, or exactly host_size).
- The finding says exact-fit is "not shipped". That is wrong: exact-fit is in 0.2.180 (24178 `size_t ef_padded = 0;   /* [exact-fit]: ...`, 24185). Its kept-exact path sets `view_size = host_size`, so the size-0 munmap already runs in 0.2.180 whenever exact-fit keeps an exact pick (the BO3 8 GB reserve case). pending-prs/exact-fit/REVIEW.md item 2 noted the missing braces but did not fix them.

## Games
Black Ops 3 (the exact-fit 8 GB reserve) runs this path. Inferred, no visible effect: the extra call does nothing. This is a correctness/clarity fix, not a game fix.

## Off switch
None. The only behaviour removed is a `munmap(…, 0)` that does nothing, so there is no old behaviour worth restoring. The patch changes no env key.

## Online
Nothing found (the finding's online check: "unmap_extra_space munmap braces"). Upstream Wine's unmap_extra_space (dlls/ntdll/unix/virtual.c) is a different function without the Madeira pool log.

## Credit
None.

## Test (iPad log)
Nothing new is logged. The `[pool-va] munmap` warning lines (ios_pool_va_warn) appear exactly as before, because they were already inside the if.

## Needs rebuild of
ntdll-unix.
