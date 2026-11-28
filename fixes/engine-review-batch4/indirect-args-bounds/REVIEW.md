# REVIEW: indirect-args-bounds

## Self-review
- Read pristine 20420-20457 (list_ExecuteIndirect), 10430-10455 (replay), 9740-9752 (mad_ic_encode clamp), 1178-1195 (struct mad_resource: size), and the users of u.ind.off listed in README.
- `max_count >= 1` here (20436 returns on 0), so `max_count - 1` cannot underflow. `args_off > size` is tested before `size - args_off`, so the subtractions cannot wrap. All math is UINT64.
- Applies cleanly: yes on pristine 0.2.180, and on scratchpad/all3 (all 53 earlier patches) with offsets only (+304). Applied together with dev-create-fail-hpdev on all3: both apply. No earlier patch touches list_ExecuteIndirect (grep of out2/, out3/, pending-prs/).
- Host check: the added function and block were extracted from the patch into a stub harness (scratchpad/hc4/ind.c), built with clang -Wall -Wextra -std=c11 (no warnings) and run: 100x16 B in 1600 B gives 100 (no log); in 1599 B gives 99; 10x20 B in 199 B gives 9; offset 60 in a 64 B buffer (dispatch, 12 B) gives 0 (skipped); 3 records with stride 32 at offset 8 in 72 B gives 2. With MADEIRA_D3D12_INDIRECT_BOUNDS=0 every count is unchanged.
- Not checked: a real build (no mingw toolchain here), or a device run.

## Laptop compile: pending

## Second review: pending
