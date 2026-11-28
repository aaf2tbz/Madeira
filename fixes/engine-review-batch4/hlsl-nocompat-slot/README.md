# hlsl-nocompat-slot (engine review E363, marker ml-erE363)

What: Madeira's [hlsl-no-compatible] logger in Wine's vkd3d-shader keeps a static table of 32 function names with a plain static counter. Two shader compiles failing at the same moment on two threads, with the count at 31, can both pass the `>= 32` check, and the second writes 64 bytes past the table. Take the slot with vkd3d's own atomic increment and never index past the table; also clamp the read loop to 32.

Why:
- wine/libs/vkd3d/libs/vkd3d-shader/hlsl.y:5690 `static char logged_names[32][64];`, :5691 `static unsigned int logged_count;`, :5701 `if (logged_count >= ARRAY_SIZE(logged_names))`, :5703 `snprintf(logged_names[logged_count++], ...)` (read in the 0.2.180 full source on the mount, which is the pristine copy for this file; scratchpad/src/Madeira has no wine/libs).
- vkd3d_atomic_increment_u32 is in wine/libs/vkd3d/include/private/vkd3d_common.h:613 (returns the new value). `min` is already used in hlsl.y (:1623).
- The race is inferred (engines call D3DCompile from worker threads); no crash seen.

Games: Crusader Kings II in theory (the logger's target). Not a reported crash. Memory-corruption fix, so written anyway.

Off switch: none. There is no behaviour change other than not writing past the table (a race could also let a name be logged twice, which is harmless). vkd3d has no Madeira env reader.

Online: Madeira-local code (upstream wine-11.22 hlsl.y has no such table; byte compare in out2/part11-vkd3d-symcrypt.md). Nothing to search.

Test: none visible on a device; [hlsl-no-compatible] lines unchanged.

Needs rebuild of: wined3d.dll (vkd3d-shader is linked into it). Shipped 0.2.180 wined3d.dll copies already carry the [hlsl-index]/[hlsl-no-compatible] strings (checked in scratchpad/ipa180), so a normal wined3d rebuild picks this up; wined3d is not in build-modules.sh's default list, name it.
