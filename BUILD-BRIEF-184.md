# BUILD BRIEF: 0.2.184 prep, from the laptop (Nov 30)

This is a small delta on 0.2.183: one script, 3 steps. It has the PC's 18:10Z follow-ups and the STP SIGBUS stop-gap. It is not a full 184 yet; more items can be added.

## 0. Get it
`git fetch origin fix/build-0.2.184 && git worktree add ../build-0.2.184 origin/fix/build-0.2.184`

## 1. Apply (on a copy of the 0.2.183 source you built 183 from)
`./apply-delta-0.2.184.sh "<0.2.183 source root>"`
- Same rules as before: --fuzz=0, a step that is already in is SKIPPED, and anything else that does not apply stops the script.
- It sets MARKETING_VERSION = 0.2.184 and CURRENT_PROJECT_VERSION = 184.

| # | step | what | off |
|---|---|---|---|
| 01 | jit-alias-release default off | 183's step 37 (fix/build-0.2.183 @ cfc9ebe1). Your 183 IPA was built from 36 steps, so it does not have it. Unity Mono games (Planet Crafter, Cult of the Lamb, Silksong) loop on "Unhandled JIT SIGBUS" stp q16,q17,[x11],#32 when PLA-205 retires a JIT page's alias. A/B on 182: 290 vs 0. SKIPPED if your tree has it. | env.MADEIRA_JIT_ALIAS_RELEASE = 1 |
| 02 | texts + 2 tests | The 9 auto-fix / gethelp-remove texts in six languages (ko/ru/zh use positional %1$d/%2$@). check-get-help: the "did it work?" question follows any Apply that changed the config (lines added or removed), as 183's gethelp-remove-lines intends. check-jit-pool-notice-now: allows auto-fix's startTrial line. | - |
| 03 | catalog | gen-config-catalog.py: env.MADEIRA_RELOC_IMAGEBASE is listed (bool, default 1; it is read through RtlInitUnicodeString, which the scan does not match). env.MADEIRA_NEEDLE_SCAN has default 0. | - |

## 2. ConfigCatalog (PC/Mac)
Run `python3 build/tools/gen-config-catalog.py`. Then check that it lists env.MADEIRA_RELOC_IMAGEBASE (default 1), env.MADEIRA_NEEDLE_SCAN (default 0) and env.MADEIRA_JIT_ALIAS_RELEASE (default 0).

## 3. Rebuilds
- ntdll-unix: virtual_ios.c (step 01, unless skipped).
- App: the string catalog.
- Nothing else.

## Your item 3 (FEX stack patch 0030)
- The laptop's 183 had no build/fex-patches file for step 18 (vmeta-load-fence): it changed FEX/ directly.
- Keep your 0030. The laptop's own version (FEX-relative paths, built from the step 18 commit) reverse-applies cleanly on the 183 tree; compare it with yours if you like.
- It is not added here, so it can't clash with yours. Please commit yours into the source so 184 starts from it.

## Checked on the laptop
- Apply: on a 183 that has step 37, 01 is SKIPPED and 02-03 are ok. On a 183 built from 36 steps, all 3 are ok.
- check-get-help and check-jit-pool-notice-now: PASS.
- check-translations: the same 3 failures as before (stale keys, 'Pair on this %@', 3 pre-existing missing texts), none new.
- virtual_ios.c (step 01): iOS clang compiles it with the same warnings as before.

## Still open
- The real STP / PLA-205 fix still needs the NOswitch log lines asked for in FROM-LAPTOP.md.
