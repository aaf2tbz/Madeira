# stuck-store-slots: review

## Self-review
- Read: server_ios.c:3936-4107 (comment, table, ios_stuck_store_check) in pristine and in scratchpad/all3.
- Only one thread calls ios_stuck_store_check (the sampler or, with out3/stuck-store-own-loop, its own loop, never both: that folder's REVIEW). So the unlocked `ios_stuck_nslots` is set and read on one thread.
- The table entries past 64 start zero (static), so they look like free slots (`seen_ms` 0) to the eviction scan, as the first 64 did.
- Switch parse: exactly "0" -> old; everything else -> new.
- Applies cleanly: yes. `patch -p1 --dry-run` on pristine 0.2.180: no offset. On scratchpad/all3 (all 53 earlier patches): offset +100 lines, no fuzz.
- Host check: the full file cannot be built on Linux (Mach headers). host-harness.c is made from the patched lines (table, the once-only switch block, the lookup/evict block) with a stub wine_log_write; `clang -Wall -Wextra` builds it with only an unused-parameter warning in the harness's own main. Results in README (Why).
- Not checked: an iOS build, a device run.

## Laptop compile: pending

## Second review: pending
