# ndr-probe-gate (engine review E163, marker ml-erE163)

What: turn the old [ndr-shift]/[ndr-param] RPC probe off by default. It reads every parameter slot of every NDR client call and prints an ERR line whenever a slot holds a small integer, which is what a normal DWORD argument looks like, so it prints up to 90 "BAD"-looking lines per process that mean nothing. The two real error probes, [ec-stacktop] (tiny StackTop) and [ctxh] (tiny context handle), stay as they are: they fire only on values that really are wrong.

Why:
- wine/dlls/rpcrt4/ndr_stubless.c:532 `for (j = 0; pStubMsg->StackTop && j < number_of_params && shift_reports < 10; j++)` runs on every call until 10 reports; :540 `ERR( "[ndr-shift] param%u ...` and the inner loop at :566 `ERR( "[ndr-param]   [%u] ...` (8 more lines per report).
- The probe's own ml229 comment (ndr_stubless.c, the block before :566) says the frame model is correct and "there is no 8-byte shift; that earlier inference was wrong".
- Logs: /mnt/project-files/logs/ow2-0.2.95-tso-2026-11-22.txt has 369 such lines (first at line 1461); /mnt/project-files/logs/sweep-0.2.101/Resident Evil 4/madeira-log.txt has 150 (first at 1486) (from the review's log check in findings.json).
- Shipped 0.2.180 has it: `strings` of Payload/Madeira.app/{arm64ec,aarch64,i386}-windows/rpcrt4.dll each contain "ndr-shift" (checked in scratchpad/ipa180).

Games: Overwatch 2 / Battle.net and Steam (Dock) logs (confirmed lines, log noise only). No behaviour change for any game: the probe is log-only.

Off switch (default off; this puts the old probe back):
```
env.MADEIRA_NDR_PROBE = 1
```
Only "1" turns it on. Read once per process (GetEnvironmentVariableA, cached).

ConfigCatalog: new key env.MADEIRA_NDR_PROBE (bool, default 0, "Debugging / logs": "[ndr-shift]/[ndr-param] RPC argument probe (ml216/ml229), log only"). Build thread regenerates the catalog.

Online: Madeira-local probe, nothing upstream to compare (review onote: none).

Test: in a Battle.net or Steam log, 0 "[ndr-shift]" and 0 "[ndr-param]" lines; with the switch at 1, they come back. "[ec-stacktop]" / "[ctxh]" still appear only if a real bad value turns up.

Needs rebuild of: rpcrt4.dll (Wine PE). It is not in build/wine-pe/build-modules.sh's default list or GAME_MODULES, so name it (`build-modules.sh rpcrt4`). The i386 and aarch64 copies need their own rebuild (not checked how; the shipped aarch64-windows farm is already known to be stale).
