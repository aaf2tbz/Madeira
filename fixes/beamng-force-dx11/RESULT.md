# RESULT: beamng-force-dx11 (laptop, 2026-11-30T02:47Z; second review, independent of the writer)

- **Apply**: PASS at fuzz 0 on my 0.2.182 tree. The diff's paths are relative to app/ (`--- a/Madeira/...`), so apply it from app/ (or with --directory=app). No 182 step touches GameRecommendations.swift.
- **Host test**: check-game-recommendations.py **FAILS as shipped**. It pins BeamNG at v2 (line 503) and its exact CHILD_ARGS line (lines 518-521). beamng-force-dx11-test.patch moves it to the v3 tuple and adds `-gfx dx11` to the pinned line; with it the test passes.
- **Swift typecheck**: 0 new errors.
- **Review: PASS WITH NOTES**
  1. MADEIRA_CHILD_ARGS **appends** to the child's command line (build/ntdll-unix/process_ios.c child_extra_args :1747 and :2795, logged `[child-args] ... appended`). So BeamNG gets `... -gfx vk ... -gfx dx11 --single-process ...`. Which duplicate BeamNG uses is unproven (README says the same). The log line confirms the append happened, and the game log's renderer line (window title "Direct3D11") will show which one won.
  2. It applies only to BeamNG.drive.x64.exe (exe name match, case-insensitive), so the launcher and other programs are unchanged.
  3. It also overrides a player who picked D3D12 in BeamNG's launcher. That is acceptable, since D3D12/Vulkan don't run there today, but it is worth a line in the README.
  4. Version path: an untouched v2 config is rewritten to v3. A changed config: RecommendedMerge only adds **missing keys**, and a player config from v2 already has env.MADEIRA_CHILD_ARGS, so **a changed config does not get `-gfx dx11` without Reset to Recommended.** Tell those players to tap Reset (or edit the line).
