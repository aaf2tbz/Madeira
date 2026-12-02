# cef-reap-big (build 185 candidate)

Base: source/extracts-184 build/ntdll-unix/virtual_ios.c. Diff: cef-reap-big.diff (+ cef-reap-big-tests.diff). Full patched file: virtual_ios.c.patched.

## What it does
A dead CEF renderer's 512 MB reserves (size 0x10000000..<0x40000000, MEM_RESERVE, made by a CEF host exe) were never unmapped (only >=1 GB "jumbo" grants were tracked). Now they are remembered in the grant table (32 -> 256 entries), and `ios_sc_reap_dead()` releases them after a grace of 2000 ms once the owner pseudo-process is dead. A live owner's own NtFreeVirtualMemory drops its entry. A stale dead entry at a reused address is dropped before noting. Jumbo behaviour is unchanged.

## Off switches (game's own config)
- `env.MADEIRA_CEF_REAP_BIG = 0` turns the new path off (default on).
- `env.MADEIRA_CEF_REAP_GRACE_MS = N` changes the grace (default 2000).
- Only active when the CEF gate is on (`ios_sc_cef_enabled()`) and the process is a CEF host.

## Proving log lines (SoD2, iPhone, 183)
- 7e6806e5 line 52996: `[mmap-place] ml1027 NO GAP FITS size=0x20010000 after 147627 regions (... largest gap 457 MB ...) -- the map really is full for this size`
- 69d8869a line 51641: same message, 145585 regions, largest gap 479 MB.
- Baseline before renderers: `[phys-map] rev=ml359 cycle=2 regions=112211` (69d8869a line 11738).
- 69d8869a: 8 renderer exits `exit_code=0xc0000005` (lines 31324, 34715, 37759, 42429, 46133, 49678, 52127, 54160), then `exit_code=0xc0000017` (STATUS_NO_MEMORY) from line 54290, 9 total; `Failed to launch child process.` x63 from line 54307; 60 UnrealCEFSubProcess spawns.
- 7e6806e5 `[bigres]` totals grow 2560 -> 4864 -> 7168 -> 9472 -> 11776 -> 14080 -> 16384 MB, one step per renderer start (each start = 4-5 reserves of 512 MB). 69d8869a last `[bigres] ... total=16640 MB`.
- Code gap: zero `[sc-cef] reclaimed a dead` lines in either log (pre-patch), and virtual_ios.c comment "a pseudo-process's views are not unmapped when it dies".

## UNPROVEN (say so)
- Whether the 512 MB reserves are THE class that exhausts the map. Region count grew ~112k -> ~147k and the FEX 16 MB spans also grew (~238 -> ~415), so other classes contribute. The patch logs `[cef-reap-big] N freed, M MB so far`; the next SoD2 log shows how much really came back.
- Why the first renderers crash (0xC0000005 at libcef.dll+0x2212d4f, null field read). Not fixed here.
- Why the Arkose puzzle says "cannot connect to a verification server". Not fixed here.

## Host tests (container, extracts-184 base)
PASS: check-cef-cmdline, check-cef-pa-exes (count 7 -> 8, change in tests/), check-sc-layout, check-cef-reap-big, check-cef-reap-big-sim (real grant-table code vs a fake address space; ASAN/UBSAN clean).
Fail identically on the untouched base (source files missing from the extract, not this change): check-dock-installers, check-dock-reset, check-game-recommendations, check-sc-cef-gate.
NOT done yet: build/ntdll-unix/build.sh compile check on the laptop/build thread (only the extracted functions were compiled).

## Retest (iPhone/iPad, 185)
State of Decay 2 (pass: `[cef-reap-big]` lines show freed MB, `[bigres]` totals stop climbing, no NO GAP FITS, no 0xc0000017 storm), Big Picture, Halo MCC launcher, Cyberpunk launcher, BeamNG menu, Social Club games (GTA V, RDR2).
