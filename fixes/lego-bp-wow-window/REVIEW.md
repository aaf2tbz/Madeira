# REVIEW: lego-bp-wow-window

Written by a laptop helper agent, reviewed by a separate agent, then rescoped by the laptop (default off, Big Picture only).

**Verdict: PASS WITH NOTES**
1. The analysis is proven. The only placeholder drop is in the pressure tick (:16723), and the only window munmap is its remove_reserved_area (:16733). The other remove_reserved_area caller is below 4 GB. Teardown uses MAP_FIXED, not munmap. The 16 KB page's owner is unproven (any later allocation can take the hole).
2. The code is correct. `idle` is recounted under ios_wow_mutex on each pass, so N idle → N-1 released and 1 kept. 0 idle → nothing kept, and the "every placeholder is in use" log still prints. kept=1 breaks with base=0, so nothing is released on that pass.
3. Side effect (the reason for default off): with KEEP on, a session that has one placeholder keeps its 4 GB. The tick then also never sees `!ios_wow_placeholder_count`, so it re-scans every ~10 s under pressure (cheap).
4. The off switch is exact. The static cache race is benign (same pattern as threshold_mb).
5. Not checked: whether keeping 0x72 starves the Big Picture session's 64-bit side (the web helper). Watch for ENOMEM / `[jumbo]` refusals in the retest.

## Retest
LEGO Star Wars TCS from inside Big Picture with list v8.
- Expect `kept the last idle placeholder B=0x7200000000` and LEGO's `adopted placeholder B=0x7200000000`, with no BOOT FAILED 'guest-window-reserve'.
- Also check that SteamService.exe restarts still work.
