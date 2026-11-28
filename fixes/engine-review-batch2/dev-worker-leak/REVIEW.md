# REVIEW: dev-worker-leak

## Self-review
- Read device_Release (F:12069-12121) and both workers (F:11027-11045 retire, F:11080-11144 fence).
- On a fence-worker timeout the function returns before anything is freed. The worker keeps a valid `d`, and once its queue empties it exits through F:11093, because fence_quit is already set.
- On a retire-worker timeout the fence worker has already stopped and its handle is closed. Returning then leaves `d` (and the retire thread) alive.
- `mad_gpu_completed` is defined earlier in the file (F:4785), so no forward declaration is needed.
- If WaitForSingleObject returns WAIT_FAILED, that also counts as "not stopped" and the device is leaked. That is the safe side.
- The env parse is explicit: only "0" turns it off.
- Applies cleanly: yes. Dry run on pristine passes. It also applies alongside lazy-fail-log, rs-heap-flags, diag-quiet-defaults, d3d12-dual-source-mrt and d3d12-residency-noop (offsets only). child-devref must come after it.
- Host check: no mingw here, so the full file was not compiled. mad_dev_leak_on_hang and the rewritten device_Release head (with the stub types) were compiled with clang -Wall -Wextra and run in scratchpad/hc2/pe_snip.c, with no warnings. Braces and parentheses balance in the diff.
- Not checked: a real build, and a real hang on a device.

## Laptop compile: pending

## Second review: pending
