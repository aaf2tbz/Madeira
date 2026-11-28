# tid-dead-atomic review

## Self-review
- All four uses of ios_tid_dead (pristine :8888, :8892, :8904, :8910) are covered; grep finds no other reader or writer (no memset).
- __atomic_fetch_or / __atomic_fetch_and on an unsigned char with RELAXED order: the bitmap was never used for ordering, so RELAXED keeps the old semantics; clang supports byte atomics on arm64 (LDSETB/LDCLRB with LSE, else LL/SC). Not compiled for iOS here.
- Applies cleanly: yes, on pristine (no offset) and on scratchpad/all3 (offset +278, no fuzz), alone and with the other two batch-4 memory patches.
- Host check (host-test/RUN.txt): gen.py extracts the bitmap and its three functions into e179.c; one thread toggles tid 0 while the main thread toggles and checks tid 1 (same byte), 20M rounds. gcc -O2 -Wall -Wextra and clang -fsyntax-only: no warnings. At -O0 (separate load and store, like arm64 ldrb/orr/strb) the unpatched code loses 2881 (pristine) / 8922 (all3) updates; the patched code loses 0. At -O2 on x86-64 the old code showed 0 (x86 has a single-instruction byte OR), so the reproduction depends on the -O0 build.
- tests/host: 89 scripts that read virtual_ios.c, all3 before/after all three batch-4 memory patches: identical exit codes (68 pass, 21 pre-existing failures). host-test/res-*.txt.

Laptop compile: pending

Second review: pending
