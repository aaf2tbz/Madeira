# jumbo-hold-lock review

## Self-review
- Function names are kept (ios_jumbo_holdback_take / _carve), and their bodies keep the munmap before ios_va_release_note, which tests/host/check-place-proof.py asserts (it failed with a first version that wrapped renamed functions; this version passes).
- Every exit of both functions unlocks: take has one refusal return and the success return; carve has five refusals (goto refuse) and the success return. Host check calls a refused carve and a refused take, then a take, under a 20 s timeout: no hang.
- Init paths (ios_jumbo_holdback_init, the RDR2 hold) still write the globals without the lock; both run once at boot (loader_ios.c:3470, virtual_init) before guest threads exist. Not changed.
- Applies cleanly: yes, alone and with the other two batch-4 memory patches, on pristine (no offset) and on scratchpad/all3 (offset +30, no fuzz).
- Host check (host-test/RUN.txt): e242.c extracts the lock and both functions; gcc -O2 -Wall -Wextra -pthread and clang -fsyntax-only: no warnings. Two threads take a 4 GB hold for 1 GB at once (barrier, munmap stub sleeps 2 ms): unpatched 50/50 rounds give the hold to both, patched 0/50; carve alone gives the top 1 GB and leaves 3 GB.
- tests/host: 89 scripts reading virtual_ios.c on an all3 shadow tree, before/after all three batch-4 memory patches: identical exit codes (68 pass, 21 pre-existing failures). Before the fixture line, check-rdr2-va-hold.py failed (PTHREAD_MUTEX_INITIALIZER undeclared) and check-place-proof.py failed (wrapper version); both pass now.
- Full virtual_ios.c not compiled (no iOS SDK).

Laptop compile: pending

Second review: pending
