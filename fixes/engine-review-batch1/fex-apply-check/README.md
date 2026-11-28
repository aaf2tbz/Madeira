# fex-apply-check (engine review item 2, marker ml-er2)

## What
build/fex-patches/apply.sh now tests every patch, instead of treating every patch numbered below the highest applied one as applied.

A patch can't simply be reverse-checked on its own: the script's own comment (apply.sh:29-30) says a later patch can change lines an earlier one touched. On the shipped tree, a plain per-patch `git apply --reverse --check` fails for 11 of the 27 applied patches (0003, 0005-0009, 0011, 0015, 0016, 0018, 0022). So the script does this instead:

1. It copies only the files the patches touch (from `git apply --numstat`) into a scratch directory under `mktemp -d`. The directory is made its own empty git repo, so the paths resolve relative to it, and it is removed on exit.
2. It walks from the highest patch down. A patch whose reverse applies there counts as applied, and it is then reversed in the scratch copy. That way the patch below it is tested against the tree it was written for.
3. It walks up again on the real FEX tree:
   - applied patch: `already applied` (the same message as before)
   - otherwise, if `git apply --check` passes: it applies the patch (`applied`, as before)
   - otherwise: `<patch> is not applied and does not apply on FEX <rev>` and `exit 1`.

The real FEX tree is only changed by step 3, as before. `--revert` is unchanged.

## Why (evidence)
- build/fex-patches/apply.sh:31-32 "Find the last patch that is applied (the highest one whose reverse applies cleanly ...), report the ones up to it as applied"; :39-40 `if [ $i -le $last ]; then echo "fex-patches: $(basename "$p") already applied"`. Reviewer: part1-fex.md:30-36.
- Host demonstration on a copy of the shipped tree. The queued fex-cpu-count patch, dropped in as `0005a-…` so it sorts below 0027:
  - The OLD script prints `fex-patches: 0005a-cpuid-htt.patch already applied`, and the build goes on without it.
  - The NEW script prints `… is not applied and does not apply on FEX` and exits 1. In fact the patch neither applies nor reverse-applies on the shipped tree.
- Host demonstration: patch 0012 reverse-applied out of the middle of the shipped tree.
  - OLD: `0012-fexcore-pop-rsp-fault.patch already applied`, so it is silently missing.
  - NEW: `applied 0012-fexcore-pop-rsp-fault.patch`, and the tree is again byte-identical to the shipped tree (md5 of every file).

## Queued FEX pending-prs that reuse 0005-0008 (do not drop in by name)
build/fex-patches already has 0005-windows-ios-section-views, 0006-windows-ios-fo4-alias-miss-probe, 0007-windows-ios-jit-inval and 0008-windows-ios-assert-dump (ls build/fex-patches). Each queued folder's README says "goes into build/fex-patches/". The state below was checked with `git apply --check` / `--reverse --check` on a copy of the shipped tree (0001-0027 applied):

| Folder | File now | State on 0.2.180 FEX | Proposed name |
|---|---|---|---|
| fex-cpu-count | 0005-cpuid-htt-bit-and-apic-id-size.patch | neither applies nor reverse-applies (CPUFeatures.cpp:159, CPUID.cpp:470 hunks fail): needs a rebase | 0028-cpuid-htt-bit-and-apic-id-size.patch |
| fex-repne-bsf-bsr | 0006-decoder-repne-bsf-bsr.patch | applies on top of 0001-0027 | 0029-decoder-repne-bsf-bsr.patch |
| fex-wow-rax-zext | 0007-wow64-zero-extend-syscall-status.patch | applies on top of 0001-0027, also after 0006-repne (checked in sequence) | 0030-wow64-zero-extend-syscall-status.patch |
| fex-skip-reserve-track | 0008-skip-reserve-only-allocations.patch | neither: needs a rebase (as the engine-review queue notes say) | 0031-skip-reserve-only-allocations.patch |

No queued folder uses 0028 or higher (`ls pending-prs/*/*.patch` for 0028-0099 finds none). Whoever lands these renames them when copying; this folder does not edit them. With this patch, a misnumbered or stale one stops the build instead of being reported as applied.

## Games
Indirect, from part1-fex.md:33: a fix that the log reports as "in" but that is missing. Examples: SecuROM games (repne BSF/BSR) and 32-bit games (RAX zero-extend), once those land. Inferred; no shipped build is known to have skipped a patch.

## Off switch
None (build script only; FIX-BRIEF rule 3). Revert the patch to go back.

## Online
Nothing specific found. git-apply documents `--check` and `--reverse` (https://git-scm.com/docs/git-apply/2.43.0). This is a local build script.

## Credit
None.

## Test
On the laptop: build/fex-arm64ec/build.sh or build/fex-wow64/build.sh (both call apply.sh: fex-arm64ec/build.sh:16, fex-wow64/build.sh:12) should print `already applied` 27 times on the current tree. Look for no `is not applied` line and no exit 1.

## Needs rebuild of
Nothing at run time. It affects how FEX is prepared before the FEX (ARM64EC / WOW64) build.

## Clash with other pending-prs
None touch build/fex-patches/apply.sh (grep of the `+++` headers in pending-prs/*/*.patch). fex-flush-own-lock edits 0003-…patch and build/fex-patches/README.md, not apply.sh. Item 2 of the engine-review list also mentions fex-ios/build.sh not calling apply.sh (part1-fex.md:182-188). That is not in this folder.
