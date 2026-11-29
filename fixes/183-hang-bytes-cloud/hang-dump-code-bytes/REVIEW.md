# REVIEW: hang-dump-code-bytes
Status: WRITTEN. Needs the compile check and a second review.
Check:
1. The read happens after thread_resume. ios_ts_read checks readability (the same helper the sampler already uses for stacks), and code pages are stable, so it doesn't need the thread suspended.
2. Buffer: it appends only when n < sizeof(line) - 90. 24 bytes take 48 hex characters plus " code=".
3. `i` is unsigned, the same type the function already declares. The buffer is `unsigned char` (no stdint dependency).
4. getenv is called once, from the sampler's dispatch thread, not from a signal handler.
5. Off switch MADEIRA_TS_CODE_BYTES = 0 gives the old line exactly.
