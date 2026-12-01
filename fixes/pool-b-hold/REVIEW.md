# REVIEW pool-b-hold-1
## Author self-check (xcl/Halo thread, Dec 1)
- Only runs when the first placeholder exists and the stack/intruder above it is known; start forced >= placeholder end (early-pool-above case cannot hold a run below the pool).
- PROT_NONE reservation, released before the pool request in the same place as the first one; earlyPoolReleased path (second launch in one app run) does not release again: CHECK - B is released only in the first-release branch; on a later launch it is already gone. OK.
- Upper bound 0x180000000 matches pool-split's "between the pool and 0x180000000".
- Risk: the 223 MB mapping's owner cannot map there; it may fail instead of moving if no other hole fits (unproven). Off switch pool-b-hold = 0.
## Second review: OWED (not the author). Verdict pending.
