# REVIEW heal-host-page-prot

## Self-review
- Read: bus_handler [wr-strip] block (:16248-16309) and [bus-reheal] block (:16311-16348), ios_page_expected_prot (:32034-32046), get_page_vprot (:13863-13874), get_host_page_vprot (:13897-13917), get_unix_prot (:14465-14476), mprotect_range_raw (:22482-22504).
- The "stripped" decision still uses the 4 KB page (`want & PROT_WRITE`), so what is detected is unchanged; only the protection applied, and whether a heal is tried, change.
- Judgement call: when the host page as a whole is not writable (a guard or read-only neighbour), the store is not healed and becomes an AV. That is what Wine's normal protection path would give that host page. If a game relied on the old heal there, the off switch restores it.
- Applies cleanly: yes. Pristine: clean. all3: clean (offsets 23/52/382), no fuzz. With the other five batch-4 Signals patches in both orders: no fuzz (the helper was placed before bus_handler to keep it away from split-store-trap-check's insert). With bo3-stp-sd-emul + oversize-reserve-min-mb + fh6-keep-jit-regs: clean.
- Host check: `ios_er_heal_prot` extracted and compiled with gcc -std=gnu11 -Wall -Wextra (stub host-page query); it logs and returns the host-page value when they differ. virtual_ios.c's new function was checked by reading only (it calls two existing static functions above it).
- NOT checked: full compile (no iOS SDK); no device run.

Laptop compile: pending
Second review: pending
