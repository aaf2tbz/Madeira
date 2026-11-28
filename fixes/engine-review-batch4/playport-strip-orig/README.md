# playport-strip-orig (engine review E171, marker ml-erE171 in this README only)

## What
Clean copies of `pending-prs/fex-playport-split-mono/patches/0001-0004`. The queued 0001-0003 also CREATE nine `*.orig` files (left-over `patch` backups) in the FEX tree. These copies drop only those nine new-file sections and fix the diffstat summary lines. Every real change is byte-for-byte the same.

Files: `patches/0001-...0004-*.patch` (same names as the queued ones). They replace the queued copies; use them the same way (FEX-root paths, `git apply` / `git am` from the FEX dir, as before). No code change, so no source marker and no off switch.

## Why
- `grep '^+++ .*\.orig'` on the queued patches: 0001 adds `FEXCore/Source/CMakeLists.txt.orig`, `FEXCore/Source/Interface/Config/Config.json.in.orig`; 0002 adds `Dispatcher.cpp.orig`, `Dispatcher.h.orig`, `AtomicOps.cpp.orig`, `JITClass.h.orig`, `Arm64.cpp.orig`, `CoreState.h.orig`; 0003 adds `Frontend.cpp.orig`. The 0001 summary said `5 files changed, 1188 insertions(+)` for 3 real files with 12 insertions.
- Engine review part1 finding 7 (E171) reports the same.

## Games
None directly. Tree hygiene: nine stray copies of large sources in the FEX build tree, confusing diffs and greps.

## Off switch
None (patch files only, nothing runs).

## Online
Not applicable.

## Credit
The patches are the queued Playport ports (see the queued PR.md); unchanged apart from the removed sections.

## Not done (owner's call)
- The author line is still the placeholder `From: x <a@b>`. Set a real author/credit before `git am`.
- 0001 still turns StrictInProcessSplitLocks on by default for iOS (64-bit timing change, noted in E171/E086); unchanged here.

## Test
On the build machine: apply 0001-0004 in order; `git status` in FEX shows no `*.orig` files.

## Needs rebuild of
Nothing by itself (FEX only if the playport patches are applied).
