# bo3-needle-scan (BO3, LOG ONLY, rev needle-scan-1)
Nov 29 2026, BO3 thread. Ours (no BCD code). ntdll unix, file.c only. Off by default; on with `env.MADEIRA_NEEDLE_SCAN = 1` in BO3's own config; off again with 0 or by removing the line. Goes in build 183.
Host check: needle_scan.inc compiles with gcc -Wall -Wextra and runs on a fake 20 MB file (tested: finds a planted needle across an 8 MB chunk boundary, reports the first differing byte, reports IDENTICAL for an unchanged buffer). NOT built with the iOS SDK, NOT device-tested.
## Why
Every BO3 run: the checker thread reads blackops3.exe (106 MB) into guest memory, runs 7 FNV-1a searches over it, finds none (our probe says "likely NOT found"), then calls NtTerminateProcess(0) ~13 s later. FINDINGS items 3 and 5 showed none of the 7 strings is in any Windows or Steam file we have, but the BO3 exe itself was never scanned (it only exists on the iPad drive, not on the PC). If the strings are EXPECTED in that file, then either our read hands the game different bytes than the file holds (an emulation bug), or the file on disk really lacks them (then a different cause).
## What it logs (first big .exe read only)
- `[needle-scan] MATCH guest-buffer recN ... file-off=0x..` / `MATCH file-on-disk ...` (none = not found)
- `[needle-scan] guest buffer is IDENTICAL to the file on disk` or `DIFFERS ... file-off=0x..` (first differing byte)
Decision table: buffer DIFFERS -> our read path corrupts data: fix that (real emulation fix). Buffer identical and file HAS matches -> the game's own search should find them: the search then fails because of how we run it (FEX/EC bug), next probe on that. Neither has matches -> the 7 strings are for something else (process/module list, memory); next look at what else the checker reads (see plan).
## Rule 9
Read-only. Reads the same file through a second fd; changes nothing the game sees. Cost: ~1-2 s on the reading thread once.
## Retest
plans/retest-queue.md row 55 (BO3 config + env.MADEIRA_NEEDLE_SCAN = 1, send the [needle-scan] lines).
