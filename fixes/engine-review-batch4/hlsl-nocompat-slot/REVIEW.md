# Self-review
- Read hlsl.y:5680-5715 and vkd3d_common.h:595-620 (mount full source = pristine for this file).
- Applies cleanly: yes on the pristine file (scratchpad/src/Madeira and all3 lack wine/libs; no earlier patch touches it).
- Host check: the changed block was extracted into a stub program (scratchpad/hc4/h.c) with __sync_add_and_fetch for the atomic and run with 8 threads x 200 distinct names under gcc -fsanitize=address: 32 names logged, no ASan report, rc 0. The whole hlsl.y (bison) was not built.
- Possible warning: none seen with -Wall -Wextra in the stub (min of uint32_t and size_t).

Laptop compile: pending

Second review: pending
