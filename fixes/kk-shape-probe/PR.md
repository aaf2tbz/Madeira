# kk-shape-probe (number 0034 in the laptop KK order of Dec 1 (0010 archive-cap ... 0033 Playport pack); it was 0011 at first; only needs 0009 + 0010 context in mtl_compiler.m; Mesa 26.3.1)
Why: Detroit's first compile is 98% Apple Metal pipeline compile (~1.1-2.2 s each, 7-8 in flight). We don't know whether time follows shader size, or whether the device CPU is full during the compile. Needed to choose between trimming generated shaders, a bigger compile pool, or background compile.
What: diagnostic only. env.MADEIRA_KK_SHAPE_PROBE = 1 (default OFF) logs `[kk-shape]` every 10 s: compile time per size bucket of (vertex+fragment) MSL bytes (<20KB, <100KB, <250KB, >=250KB), the 5 slowest pipelines with their vs/fs sizes, this process's CPU cores used, and whole-device CPU busy % (host_statistics) since the last line.
Off switch: unset or anything but 1 = no change. It works without the archive switch.
Run: Detroit alone, archive OFF (so compiles are real), ~10 min, iPad, then read the [kk-shape] lines.
Unproven: not compiled; the compile service runs in another process so own-cpu can look low while device-cpu-busy tells the real load; library-pointer to size lookup is a lossy 65536-slot table (a miss counts as 0 KB).
No other game is touched unless the env line is set. Code is ours (MIT).
