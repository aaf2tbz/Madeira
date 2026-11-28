# REVIEW: child-devref

## Self-review
- Creation paths: resources have one constructor (mad_create_resource_at, F:15115-15321), whose two successful endings are `hr = res_QI(...); res_Release(...)`. The reference is taken just before each res_QI, so the error paths that `free(r)` earlier never took one, and a failed QI drops it through res_Release.
- The other resource paths all go through it: committed, placed, reserved (F:20838) and swapchain buffers (F:21863). The presenter back buffer (F:22922-22931) is embedded and has owner NULL, so it takes no reference.
- Queues: one constructor, F:12127-12162. Heaps: one constructor, F:15398-15431.
- Destroy order: the device reference is dropped after `free()` of the child, using a pointer saved before the free.
- Reference cycles: the device holds no counted reference to any queue, resource or heap. `d->queues[]` is a raw registry (F:12155). mad_device_flush_all (F:10957-10971) only holds a temporary queue reference, which cannot be the last device reference, because the queue holds one.
- Worker-thread teardown: thread ids are recorded via CreateThread's lpThreadId (F:11055 and F:11155 in pristine). device_Release re-adds the reference and hands it to mad_dev_release_later. I did not use GetThreadId, to avoid any dependency on header versions.
- Lock concern (inferred, not proven): device_Release can now run inside a child's Release. Every call site I read releases resources outside its own locks (F:5345, 7297, 13669, 13742 "outside the lock"). memheap_Release drops the device after leaving heap_lock. I did not audit every caller.
- Applies cleanly: yes, on pristine + dev-worker-leak, and together with lazy-fail-log, rs-heap-flags, diag-quiet-defaults, d3d12-dual-source-mrt and d3d12-residency-noop (offsets only). It does not apply on bare pristine (1 hunk next to dev-worker-leak), by design.
- Host check: no mingw here, so the full file was not compiled. mad_child_devref_on, mad_dev_ref, mad_dev_release_later and the new device_Release head were compiled with clang -Wall -Wextra and run in a stub harness (scratchpad/hc2/pe_snip.c), with no warnings. Braces and parentheses balance in the diff.
- Not checked: a real build; device teardown order on a device; games that leak resources now also keep their device.
- Risk: medium. Teardown order changes.

## Laptop compile: pending

## Second review: pending
