# Wine: three ntdll fixes from Hadron (Mac twin project)

Online: https://github.com/Broyojo/hadron/tree/main/patches/wine (0035, 0056, 0057). Licence LGPL-2.1 (wine). Credit Broyojo. Hadron marks its patches as LLM-generated, so review them line by line.

They apply on our wine tree (base/zips/wine, dlls/ntdll/unix) in order 0001-0004. No version bump: these are cherry-picks.

| Patch | What | Why it might matter on iOS | Off switch |
|---|---|---|---|
| 0001 (Hadron 0035) | A writable shared image section that is not 16K-host-page aligned gets a private copy instead of failing to load the image | iOS has 16K pages too. Before this, the image failed with "Could not map ... shared section" | `env.MADEIRA_WINE_SHARED_SECTION_COPY = 0` |
| 0002 (Hadron 0056) | Before writing an exception frame on a stack outside the thread's own (for example an x86 emulator's stack), check the pages are committed and writable, and end the process if they aren't | On Darwin a fault inside the handler with its own blocked signal is retaken forever, so the game **hangs** instead of crashing | `env.MADEIRA_WINE_FRAME_CHECK = 0` |
| 0003 (Hadron 0057) | syscall_dispatcher_return_slowpath keeps doing pthread_kill(SIGUSR2) until usr2_handler has run, and the handler ignores SIGUSR2s that aren't for it | On Darwin sigprocmask() is process-wide (steamclient's OpenSSL CPU probe calls it). If the handler doesn't run, the fast return leaves x16/x17 = pc/sp, and FEX ARM64EC keeps its call-ret stack in x17, so you get random crashes after NtContinue | `env.MADEIRA_WINE_USR2_RETRY = 0` |
| 0004 | ours: the three switches, read once at start-up | | |

Which of our games: unproven. No log line yet. To check: grep the logs for "Could not map" + "shared section" (0001) and "no room for the exception frame" (0002 prints it once it's on).
