# REVIEW: halo-pool-child-reserve

Writer: laptop. Second review: a separate reviewer agent on the laptop, given only the patch and the code. It was not given the writer's conclusions.

**Verdict: PASS WITH NOTES** (no correctness bug found).
1. Limit (proven): the only caller that passes 0 (`ios_pool_take_freed_for_tail`, freelist only) is left alone. Every other caller passes `pool_size - ios_jit_tail_reserved`. The `: 1` floor keeps the big-image slot logic working. The only head bump is `jit_pool_offset = cand + alloc_size`.
   - Note: main-process requests reach `bump_short` (grace wait) and `keep_big` 8 MB earlier. This only changes timing.
2. Tail check (proven): it cannot underflow, because `pool_tail_off < jit_pool_offset` short-circuits first. Both refusal paths still unreserve. With holes the reserve is only under-enforced, which is harmless.
   - Note: FEX steps down 8 MB sooner when the pool is full.
3. TLS flag (proven): it is set and cleared on the boot thread around both calls, and cleared before CHILD_BOOT_FAIL and NtTerminateProcess. Every early return passes back through the wrapper.
   - The x18 trampoline space is in the same allocation.
   - Unproven: the share-probe thread runs without the flag, which is the safe side.
4. Lazy getenv cache: races are benign (same value, aligned store).
5. Off = 0 restores 0.2.181 exactly, plus one getenv and one log line.
6. __DATA grows by 8 bytes (one size_t) and there is one `__thread int`, the same pattern as existing switches. __bss is unchanged. That is far under the 1 MB limit; the PC decides whether it counts.
