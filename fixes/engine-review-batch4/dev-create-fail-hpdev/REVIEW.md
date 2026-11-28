# REVIEW: dev-create-fail-hpdev

## Self-review
- Read pristine 1105-1130, 10518-10524, 12088-12095 and 21625-21685.
- The added line uses `g_hp_dev` (declared at 1108, file scope) and `d` (in scope). Nothing between 21638 and 21677 uses g_hp_dev on the failure path.
- Applies cleanly: yes on pristine 0.2.180, and on scratchpad/all3 (offset +411; +436 after indirect-args-bounds). No earlier patch touches this failure path (grep of out2/, out3/, pending-prs/ for "no Metal device or queue available": none). out2/child-devref and out2/dev-worker-leak change device lifetime elsewhere, and the hunks do not overlap.
- Host check: not compiled (a single statement; there is no stub harness for the creation function). Not run.

## Laptop compile: pending

## Second review: pending
