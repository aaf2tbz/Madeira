# guest-bytes-probe-off (engine review E192, marker ml-erE192)

Patch: `guest-bytes-probe-off.patch`, against pristine 0.2.180. Apply with `patch -p1` from the Madeira root. File: `wine/dlls/ntdll/signal_arm64ec.c` (prepare_exception_arm64ec).

## What
For the first 4 access violations of every x64 process, prepare_exception_arm64ec runs the ml631-ml639 [guest-bytes] / [3view] probe. It hashes 16 KB of three views of the faulting JIT page and runs three more byte loops, all with plain reads, inside exception dispatch. ml948 already recorded one raw read in this block faulting recursively. The views it reads are exactly the ones that may be stale or unmapped when the probe matters. This patch skips the probe by default. It is diagnostic only: it logs and changes nothing (its only call is the read-only `unix_ios_jit_alias_probe` table walk).

## Why (evidence, 0.2.180 source)
- :7365-7366 `static int gb_n;` / `if (gb_n < 4)`. No switch.
- :7387-7392 "ml948: THIS DUMP USED TO CRASH THE HANDLER. ... it read 64 bytes from an unmapped address INSIDE exception dispatch and faulted recursively."
- :7472-7483 `const unsigned char *g = (const unsigned char *)(ULONG_PTR)pp.base;` and `for (k = 0; k < 0x4000; k++)` hashing g, px, pw with plain loads. Also the LASTWRITTEN and TAIL loops and the RX/RW compare later in the same block (the finding cites :7525-7577).
- :7356 "Bounded and read-only: capped firings, no allocation, no locks".

## Games
None tied. Any x64 game whose first 4 AVs come from a wild RIP (the ml948 case "guest RIP became 0x204d5241"). Unproven for current failures.

## Off switch
```
env.MADEIRA_EC_GUEST_BYTES_SKIP = 0
```
`0` runs the probe again, as before. Unset or `1` = skipped (default). Read once.
**ConfigCatalog:** new key MADEIRA_EC_GUEST_BYTES_SKIP (ntdll PE, default 1 = skip). Regenerate the catalog.

Online: findings.json online check: https://github.com/wine-mirror/wine/commit/fc0d79cf5 (upstream ARM64EC exception dispatcher rework) is related only; the probe is Madeira-local. Not re-searched in this batch.

Credit: none (own code).

## Test (iPad log)
- Default: no `[guest-bytes]` / `[3view] ml639` lines. The `[guest-rip]` lines before the probe still print.
- With `env.MADEIRA_EC_GUEST_BYTES_SKIP = 0`: the probe lines come back (first 4 AVs).

## Needs rebuild of
ntdll PE (wine/dlls/ntdll, ARM64EC).
