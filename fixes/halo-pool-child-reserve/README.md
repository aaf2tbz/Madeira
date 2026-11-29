# halo-pool-child-reserve (for build 182; laptop, 2026-11-29)

Halo MCC (build 181): Halo's Chromium panel stays blank because each `UnrealCEFSubProcess.exe` renderer dies at boot (0xc0000142). Its own EC ntdll got no room in the JIT pool: `[jit-pool] EXHAUSTED (image ...): want=0x1f8000`, seen in `load_child_ec_ntdll`. HALO-PLAN.md idea 1.

## Change (build/ntdll-unix/virtual_ios.c, loader_ios.c)
- A small part of the gap between the head bump and the tail, 8 MB by default, is kept for **the ntdll stage of a child's boot**. That covers both its own EC ntdll (`ios_load_child_ec_ntdll`) and its ntdll copy (`ios_jit_copy_module_for_child`).
- Other head requests (images, anon RWX) stop bumping when only the reserve is left. So do new FEX tail carves. Freed-range reuse is unchanged.
- How it works: a thread-local flag is set around those two calls in loader_ios.c, and `ios_pool_alloc_range_ex` lowers `pool_limit` by the reserve for everyone else. The tail check refuses a carve that would leave less than the reserve. No memory is set aside, because the change only puts a limit on the counters.
- Logs: `[pool-child-reserve]` once at the first use (the size), up to 16 lines "not bumped: only the child-boot reserve is left", and up to 16 lines "child ntdll ... bumped into the reserve".

## Off switch
`env.MADEIRA_POOL_CHILD_RESERVE = 0`. Any other value is the size in MB (default 8, max 64). With 0 it behaves exactly like 0.2.181, plus one getenv and one log line.

## Hard rule check (no big static, no __bss growth, no startup vm_deallocate)
Object sizes from an iOS -c compile of both files, before → after:
- virtual_ios.o: __bss 6240964 → 6240964 (+0). __data +8 (one size_t). __thread_vars +24 (one `__thread int`).
- loader_ios.o: no change in any data section.

There is no static array and no vm_deallocate.

## Compile
iOS clang syntax compile, done on the laptop with a stand-in config.h: 0 new errors and 0 new -Wall warnings. A before/after diff of both files shows the same counts.
The real link is on the PC/Mac: rebuild ntdll-unix (virtual_ios.c + loader_ios.c).

## Limits
- Live CEF renderers can use up the 8 MB, and nothing refills it except freed ranges.
- If the pool is near full, the main process (and FEX tail growth) reaches its limit 8 MB sooner. Its grace waits also start 8 MB sooner.

## Retest
Halo, launched the same way as Cameron's. Look for `[child-end] unrealcefsubprocess.exe` with status 0 and no `EXHAUSTED` for the child's ntdll. The panel should draw.
