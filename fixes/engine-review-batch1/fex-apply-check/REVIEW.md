# fex-apply-check review

## Self-review
- Read in full: build/fex-patches/apply.sh (0.2.180). Also read the callers: fex-arm64ec/build.sh:16 and fex-wow64/build.sh:12.
- Applies cleanly: yes (`patch -p1 --dry-run` on a copy of the pristine apply.sh).
- Host check: `bash -n` passes.
- Host run (git 2.43, Linux): a copy of /…/scratchpad/src/Madeira/FEX (the shipped tree = pristine FEX plus local-changes/FEX.diff, which part1 says equals base plus 0001-0027), with build/fex-patches/*.patch next to it:
  - Shipped tree: all 27 report `already applied`, exit 0, and the tree is unchanged (md5 of every file before and after).
  - fex-cpu-count dropped in as 0005a: OLD says `already applied`. NEW exits 1 with `is not applied and does not apply`.
  - 0012 removed from the middle: OLD says `already applied`. NEW applies it, and the tree is again identical to the shipped tree.
  - `apply.sh --revert` (unchanged) reverts 27. NEW then applies 27, and a rerun reports 27 `already applied`. The final tree is identical to the shipped tree.
  - Plain per-patch reverse checks on the shipped tree fail for 11 applied patches. This is why the scratch-copy walk is used.
- Not checked: macOS bash 3.2 and Apple git were not run. `mktemp -d` with no template and `cut -f3-` exist on macOS, but this is not tested here. The real FEX checkout is a git submodule, and this copy was not a git repo, so `git -C "$F" rev-parse` printed nothing in the error line.
- Seen during the run: forward applies print git "has type 100644, expected 100755" warnings on this copy, because the copied file modes differ. The old script prints the same warnings for the same applies.

## Laptop compile: pending

## Second review: pending
