# donor-unzeroed-drop (engine review E027, marker ml-erE027)

## What
When the donor RAM pool takes back a range, it zeroes the range before putting it on the free list, because Windows guarantees that newly committed memory reads as zero. With no permanent region window, it maps a temporary window to do the zeroing. If that map failed, the code only logged and put the range back on the free list unzeroed, so the next take handed out the old tenant's bytes. Now such a range stays off the free list and is counted in `ios_donor_lost`, the same way the code already treats a range that finds the free list full.

## Why (pristine 0.2.180 build/ntdll-unix/virtual_ios.c)
- 25234-25256 `ios_donor_give`. The else branch, 25248-25251: `"[swap] ml2021 donor pool: no window for zeroing %zu bytes at pool offset %llu; the range is reused unzeroed\n"`. Then 25254-25255 `ios_donor_bytes -= len; ios_donor_free_insert( off, len );` run either way.
- The existing "lose it" pattern: 25105 `if (ios_donor_nfree >= IOS_DONOR_MAX_FREE) { ios_donor_lost += len; return; }`.
- The patch does the same: `ios_donor_bytes -= len; ios_donor_lost += len; return;` before the free-list insert. Bytes in use stay right. The range is simply never handed out again this session.
- Side note: the stats line still calls the counter "MB lost to a full free list" (26015). After this patch the counter also includes unzeroed ranges. Each drop is logged by its own line (below), so I did not change the stats text, which the host tests may match.

## Games
Only sessions with the donor pool on (Subnautica 2, Cyberpunk testers). Unproven: no log has the failure line.
- Subnautica 2, /mnt/project-files/games/subnautica-2/logs/cameron-wave13-nov7-swap-donor.txt. The pool is in use with no permanent windows (line 242: "ml2021 no permanent region windows (a give maps the freed range for its zeroing)"), and at line 10711 it reports "189 MB in use (peak 207), 131 takes". But the log has 0 "no window for zeroing" lines. That is why the review dropped this log link. The path this fix covers is live in that configuration, but the failure was not seen. I re-checked this.
- Cyberpunk 2077: unproven (only an extract log is on the mount).

## Off switch
```
env.MADEIRA_DONOR_UNZEROED_DROP = 0
```
"0" puts the unzeroed range back on the free list, as before. It is read once, on the first failed zeroing. Any other value, or no value, means the new behaviour.

ConfigCatalog: new key env.MADEIRA_DONOR_UNZEROED_DROP (bool, default 1, swap / donor pool). The build thread regenerates the catalog.

## Online
Nothing found (the finding's online check: "FEX zero memory reuse", "donor pool unzeroed"). This is Madeira's own code.

## Credit
None.

## Test (iPad log)
Only when the zeroing map fails (at most 4 lines a session):
`[swap] ml2021 donor pool: no window for zeroing N bytes at pool offset M; ml-erE027 the range is not reused (counted as lost)`.
With the switch at 0, the old text "the range is reused unzeroed" appears. The `[swap] ml1150 donor pool: ... MB lost to a full free list` figure grows by the dropped bytes.

## Needs rebuild of
ntdll-unix.
