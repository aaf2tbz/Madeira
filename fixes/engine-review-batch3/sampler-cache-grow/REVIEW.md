# REVIEW: sampler-cache-grow

## Self-review
- Read pristine madeira_d3d12.c 350-395 (device fields and lock), 1160-1170 (mad_note_sampler), 12110-12120 (device destroy), 16683-16758 (sampler cache and CreateSampler), 13205-13220 and 13344-13356 (view growth) and 17712-17748 (libshare).
- The grow path reallocs smp_cache only under the exclusive g_smp_cache_lock. mad_smp_cache_get reads it only under the shared lock (16688-16694), so no reader sees a freed block. smp_cache_n is a LONG, and the cap is an unsigned new field. The (LONG)/(unsigned) casts are on values at most 8192.
- With the switch at 0, the original calloc(512) path runs unchanged.
- The "full" log reads d->smp_cache_n after the lock is dropped. That is a log-only, benign race.
- Applies cleanly: yes, on pristine and on scratchpad/all2 (batch 1 + batch 2), with offsets only. It stacks with my other batch-3 d3d12 patches and with out3/d3d12-no-drawable-log and out3/d3d12-resize-buffers.
- Host check: mad_grow, the switch, mad_smp_cache_get and the new mad_smp_cache_put were compiled with clang -Wall -Wextra -std=c11 and run in scratchpad/hc3/smp.c. With 9000 distinct descriptions, the new mode cached 8192, all 8192 looked up with the right id and handle, and the full line was logged 4 times. With "0", it cached 512, as before. The changed failure line in device_CreateSampler was NOT compiled (no Windows/mingw toolchain here). It was checked by reading.
- Not checked: a real build, and running it on a device. The view and libshare parts of E068 are not written (see README).

## Laptop compile: pending

## Second review: pending
