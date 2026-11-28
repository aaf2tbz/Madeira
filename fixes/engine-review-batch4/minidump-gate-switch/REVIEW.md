# Self-review
- Read wine/dlls/dbghelp/minidump.c:1017-1075 (pristine).
- Change: cached helper madeira_minidump_gate_on() above MiniDumpWriteDump; the ml467 block becomes `if (madeira_minidump_gate_on()) { ... }`. With the gate off the original upstream body after the block runs. That body was compiled before as unreachable code; I did not check it on a device.
- Behaviour with no switch set: identical (gate on).
- Applies cleanly: yes on pristine and on all3 (file not touched by earlier patches).
- Host check: full file not syntax-checkable here (widl headers missing). The helper was extracted and compiled with clang -Wall -Wextra against stubs: unset/1/off/10 -> 1, "0" -> 0 plus the one log line (scratchpad/hc4/t.c).

Laptop compile: pending

Second review: pending
