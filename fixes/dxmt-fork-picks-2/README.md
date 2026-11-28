# DXMT fork picks, round 2 (fork deep scan, Nov 28 2026)

Three patches against our in-tree DXMT (Madeira 0.2.180 source, `dxmt/src`). Apply from the Madeira root with `patch -p1`. Each applies alone; listener-races and create-drain also apply together in either order (checked with patch, offsets only). NOT compiled (no Apple SDK in the cloud), NOT device-tested. Laptop compile check + second review needed.

Online: https://github.com/jdrly/dxmt/commit/08a936cc1e (branch port/127-listener-lifetime) (cherry-pick of athei 0cd8b76e9a), https://github.com/foobisdweik/dxmt-SC6/commit/9779897c3d (author dttdrv, Mullion lineage; branch main and mullion-merge), https://github.com/SwonDev/upstream-dxmt/commit/ca98fd3408. Licence: DXMT LGPL-2.1+, same as our files. Not BCD.

## 1. dxmt-listener-races.patch (winemetal_unix.c)
From Alexander Theißen (athei) 0cd8b76e9a, via jdrly 08a936cc1e. Our listener code was byte-identical to the pre-fix code.
Bug (from the commit text, checked against our code): a command queue released right after it was made can call SharedEventListener_destroy before or during _start. Then the run loop is never stopped, `event_listener_thread.join()` (dxmt_command_queue.cpp:92) never returns (hang on device release), and destroy frees the struct while Metal notification blocks still read it (use-after-free), and a notification before start spins forever.
Fix: mutex + cond + reference count; destroy stops the run loop with a queued block; notifications wait instead of spinning and are dropped after destroy.
Only the include hunk was rewritten (our top of file differs): adds `<stdbool.h>` and `<pthread.h>` after `<stdatomic.h>`.
Off switch: `env.MADEIRA_DXMT_LISTENER_SAFE = 0` keeps the old code (kept as *_legacy functions with their own struct; read once per process so create and destroy always agree).
Games: every DX11 game on DXMT. Unproven for a specific reported game: a hang leaves no log line. Candidates are the black-screen group (DRG, Grounded, R.E.P.O., Elden Ring) if they make and drop a probe device.

## 2. dxmt-create-drain.patch (winemetal_unix.c)
From foobisdweik/dxmt-SC6 9779897c3d (author dttdrv). The Wine threads that call winemetal have no autorelease pool (grep: no objc_autoreleasePoolPush anywhere in build/ or winemetal), so whatever Metal autoreleases while making a pipeline, library, function, texture or buffer stays alive until the thread ends. The commit says this leaked about 460,000 objects in one of its D3D12 tests. On iOS that is jetsam memory.
Fix: a CREATES(name) macro wraps 30 creation calls (the 33 in Mullion minus 3 we don't have: newPlacementSparseBuffer, newMTL4CommandQueue, newAccelerationStructure) in their own @autoreleasepool.
Extra Madeira change needed for safety: `_MTLDevice_newRenderPipelineState` handed back `err` without retain (the only one left in our tree; every other ret_error already retains). Inside a pool that error would be freed before the PE side reads it, so it now retains like the others (small leak on a failed pipeline only, same as the other calls).
Checked: every wrapped call returns an object from new*/alloc/copy (retained), never an autoreleased one.
Off switch: `env.MADEIRA_DXMT_CREATE_DRAIN = 0` (no pool, old behaviour; the extra retain stays).
Games: all DXMT games; most useful for shader-heavy UE games. Unproven: no log line in logs/ shows a jetsam kill tied to this.

## 3. dxmt-zero-init-infos.patch (17 files in dxmt/src/dxmt, d3d11, d3d12)
From SwonDev/upstream-dxmt ca98fd3408 ("zero-initialize Metal descriptor structs before use"). 23 `WMTTextureInfo`/`WMTBufferInfo` locals and members get `= {}` so fields the code doesn't set (gpu_address, flags, and Madeira's added fields) are 0 instead of stack garbage. Done by regex on our tree, not by applying their diff (theirs doesn't apply).
No runtime switch: the old behaviour is undefined (reads uninitialized memory), so there is nothing to switch back to. Precedent: arm64ec-acquire-release.
Check in review: none of these structs sits in a union or a C-style aggregate init (C++20 allows the default member initializer).

## Looked at and not ported
- dttdrv 8a8b6ae548 (caller owns errors): our tree already retains ret_error everywhere except the one fixed above; our PE Error is non-owning, so their Metal.hpp change would need a wider rewrite for a leak on failure only.
- dttdrv 4fe98529c8 (swap chain display-format check): our ResizeBuffers differs; low value.
- dttdrv af5ac59d76: already in base (Mullion port, MADEIRA_DXMT_MULLION_RELEASE_ZERO).
- jdrly cc14d8645f (Metal 4 residency sets, Steam browser): we don't use Metal 4 residency sets (grep: none in dxmt_presenter.cpp / dxmt_command_queue.cpp).
- Mac-Neutron 62de02395f / 190406133b: macOS NSView/window paths; iOS code differs.
- 1146839821 (67) and NikNakk (4, VR): d3d12/airconv validation and VR diagnostics; no reported game hits them.
