# RESULT already-in-check (laptop, 0.2.180-og)

Reverse-apply (patch -R --dry-run -p1 at the Madeira root), then for the ones that neither apply nor reverse-apply, a search of 0.2.180 for each added line (25+ chars).

| name | result |
|---|---|
| d3d12-root-params-64 | IN (reverse-applies) |
| fo4-alias-table-1024 | IN (reverse-applies) |
| ipad-test-hooks | IN (reverse-applies) |
| pad-active-sync | IN (reverse-applies) |
| pad-claim-recheck | IN (reverse-applies) |
| pc-header-dyntable (rev 2) | IN (reverse-applies) |
| d3d12-resize-target | IN, later form: 42 of 43 added lines present; only `static LONG state` differs (the switch state is held differently) |
| d3d12-swap-factory | IN, later form: 49 of 50 added lines present; same one line |
| guest-fault-data | IN: all 64 added lines present in build/ntdll-unix (signal_arm64_ios.c, virtual_ios.c); one hunk context moved |
| ow2-shared-section | IN, later form: Battle.net list is v9 in 0.2.180 and already carries env.MADEIRA_SHARED_SECTION_EXEC = 1 (patch wanted v6); virtual_ios.c reads the key. Do not apply (would downgrade the list) |
| section-views | IN, later form (as reported in fix/api-review-incomplete) |

Verdict: all 11 are already in 0.2.180. Apply none of them.
