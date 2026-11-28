# agpl-rpmalloc-source (engine review E281 + E368, markers ml-erE281 / ml-erE368)

Cameron's calls, Nov 28: "add the agpl", and keep our own safe copy of the rpmalloc commit, credited to willfaust.

## What
1. **AGPL (E281).** `FEX/LICENSE-MADEIRA.md` gets a "Code under AGPL-3.0 (from MetalSharp)" section. It names the files that carry MetalSharp code: section views (Core.cpp, Module.cpp, InvalidationTracker.cpp/.h, patch 0005) and Intel flags (ALUOps.cpp, OpcodeDispatcher.cpp/.h, OpcodeDispatcher/Flags.cpp, patch 0010). It credits BOR1NG (Avery Felts) and says the source is published per release. The AGPL-3.0 licence text was not shipped anywhere before. It is now in `LICENSES/AGPL-3.0.txt` and in `app/Madeira/licenses/AGPL-3.0.txt`, which the app bundles because that folder is a folder reference in Resources. Both THIRD-PARTY-NOTICES.md copies and licenses/THIRD-PARTY-NOTICES.txt point to it.
2. **rpmalloc (E368).** No willfaust/rpmalloc branch contains f7f3e0b, the commit 0.2.180 pins. I pushed that exact commit, with its full rpmalloc history, to **camhoc/Madeira branch `fix/rpmalloc-madeira-0.2.180`** (`git ls-remote` gives `f7f3e0bd735c565f3a3e3ad0e47b42ea99c61798 refs/heads/fix/rpmalloc-madeira-0.2.180`). The build now fetches willfaust/rpmalloc from there through git `url.insteadOf`:
   - CI: a workflow-level `env:` (GIT_CONFIG_COUNT/KEY_0/VALUE_0) in build.yml covers every job, including actions/checkout's recursive submodule fetch.
   - Local: the new `tools/build/rpmalloc-mirror.sh` is sourced by tools/build-ipa.sh and build-runtime-component.sh (windows).
   - BUILDING.md explains it.
   - The pinned SHA in FEX does not change, so the source built is identical. Only the fetch location changes. Credit stays with Will Faust (iOS work) and the rpmalloc authors, in THIRD-PARTY-NOTICES.

**FEX submodule note:** `FEX/LICENSE-MADEIRA.md` is inside the FEX submodule (willfaust/FEX). If a root-level patch cannot land there, ship that hunk as `build/fex-patches/0028-license-agpl-section.patch` instead. The text in the other files already covers the obligation.

## Checked
- `bash -n` on all three scripts passes, and build.yml parses as YAML.
- With the helper sourced, `git ls-remote https://github.com/willfaust/rpmalloc.git` returns the camhoc branch, and `git fetch --depth 1 <willfaust url> f7f3e0bd...` fetches "rpmalloc iOS: 4 MB spans, 1 MB medium pages, a 2 MB large ceiling".
- With `MADEIRA_RPMALLOC_MIRROR=0`, it returns willfaust's `ios-madeira` 2dc128f as before.
- The patch applies cleanly with `patch -p1` on pristine 0.2.180 plus batch 4 (build.yml is taken from the batch-4 stack).
- The AGPL text is the SPDX canonical AGPL-3.0-only text (spdx/license-list-data), because gnu.org was blocked from here. The build thread may swap in the gnu.org copy; the wording is the same.

## Off switch
- Repository variable `MADEIRA_RPMALLOC_MIRROR = 0` (CI), or the shell variable `MADEIRA_RPMALLOC_MIRROR=0` (local), fetches from willfaust as before.
- The licence text change has no switch; it is documentation.

## Online
Not applicable to E281; the obligations come from the AGPL-3.0 text itself, sections 13 and 6. E368: nothing found online.

## Still open (not this patch)
- If PR #2 on willfaust/rpmalloc (76e17c6) is ever merged, choose between it and f7f3e0b first, because they change the same lines.
- When the next build moves the pin, push the new commit to the camhoc branch, or a new fix/ branch, before tagging.
