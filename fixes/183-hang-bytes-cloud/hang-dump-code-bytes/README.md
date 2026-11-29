# hang-dump-code-bytes (for 0.2.183, Cameron picked "hang thread dump" Nov 29)

Online: MetalSharp-Wine 5cd4242f7 (Nov 28) bumps Mullion to f66d42ca, which adds "threadrip.exe". It stops each thread, takes its context, and prints module+offset, registers, the code around the instruction and stack return addresses (https://github.com/metalsharp/MetalSharp-Wine/commit/5cd4242f7). Idea only. The code here is ours.

What we already had: the ml876 thread sampler (build/ntdll-unix/server_ios.c, on by default unless MADEIRA_PROBES=0/light or MADEIRA_LEAN_DIAG=1). Every 20 s it suspends each thread and logs `[thread-sample]` with thread name, CPU %, RUN/wait, host pc/lr, GUEST rip as module+offset, FEX call-return stack and stack candidates. That already covers most of threadrip, and it keeps running through a hang.

What this adds: for a thread that is RUNNING on guest code, on the first pass of each burst, ` code=<24 bytes>` of the guest instructions at its RIP. A thread spinning in a loop (Quit not ending Wine, a load hang) then shows its instructions beside module+offset, which can be disassembled offline. Nothing changes for waiting threads. That's one extra line segment per running guest thread every 20 s.

Not added: guest general registers. FEX's static register allocation on our build isn't pinned down in the sampler (it reads rsp from x23 only), and printing wrong registers would mislead.

Off switch: `env.MADEIRA_TS_CODE_BYTES = 0`.

Base: 0.2.180 build/ntdll-unix/server_ios.c (the 0.2.181 source on the mount has the app only). Apply from the Madeira root with patch -p1. Not compiled.
