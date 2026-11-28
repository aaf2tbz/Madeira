# dxmt-so-queries: review

## Self-review
- Read the code at every file:line cited in README.md (pristine scratchpad/src/Madeira).
- Applies cleanly: yes. `patch -p1 --dry-run` passes on pristine 0.2.180 and on scratchpad/all3 (all 53 earlier patches; for files all3 lacks, pristine is the same base).
- Clashes: checked out2/out3/out4 and pending-prs patch headers for the same files. See the notes below.
- Host check: `clang++ -std=c++20 -fsyntax-only -w` with the dxmt native headers: d3d11_device.cpp and d3d11_context_imm.cpp rc 0, 0 errors (pristine and patched). d3d11_context_def.cpp has 1 error in both pristine and patched (`E_UNEXPECTED` undeclared in the host native headers, pristine line 434), so that one is unrelated to this patch. Not a mingw/ARM64EC build.
- Not compiled for iOS. Not run on a device.

## Laptop compile: pending

## Second review: pending

Clash note: pending-prs dxmt-d3d11-tex-trace (d3d11_device.cpp near :1021) and dxmt-enqueue-setevent (:1477) both still apply after this patch. Checked by dry-run, enqueue-setevent at offset 16. Hunks do not overlap. pending-prs dxmt-icey-bg-map-nocopy touches d3d11_context_imm.cpp at :189 only.
