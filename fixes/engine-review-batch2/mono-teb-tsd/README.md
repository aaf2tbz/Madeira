# mono-teb-tsd (engine review E011, marker ml-erE011)

## What
In the 64-bit (ARM64EC) FEX module, the Mono bridge used to find the current process's pending Mono event through `NtCurrentTeb()`, which is a read of register x18. It now reads the TEB the same way the rest of the iOS FEX code does: from the TSD slot at `TPIDRRO_EL0 & ~7` + `IosTebTsdOffset`.
- If that slot is empty, it falls back to `NtCurrentTeb()`, just as Module.cpp's IOSLoadTEB does.
- It is a few lines in `ios_fex_mono_take_pending`, plus an off switch that is read once in ProcessInit.

## Why (evidence)
- **The old read.** FEX/Source/Windows/ARM64EC/IosJitAlias.cpp:275: `const uint64_t Context = reinterpret_cast<uint64_t>(NtCurrentTeb()->ProcessEnvironmentBlock);`
- **It runs from CompileBlock.** FEXCore/Source/Interface/Core/Core.cpp:1774-1776 (`IosMonoTryActivate` calls `ios_fex_mono_take_pending`).
- **The WOW64 copy already made this change**, with the reason. FEX/Source/Windows/WOW64/IosMonoBridge.cpp:126-129: "Via CurrentTEB(), not NtCurrentTeb(): this runs from CompileBlock, long after Metal/libobjc/mach calls have had a chance to clobber x18, and a garbage TEB here would read a garbage PEB and silently match the wrong pseudo-process's pending slot."
- **The same ARM64EC file already does it this way.** IosJitAlias.cpp:679-680, for IosMainImageBase: "The TEB comes from the TSD slot (TPIDRRO_EL0 + IosTebTsdOffset, as Module.cpp IOSLoadTEB does), NOT NtCurrentTeb(): that reads x18, which iOS clobbers, and this runs from CompileBlock."
- **Module.cpp:304-327 (IOSLoadTEB)** is the helper this copies, fallback included. It is `static inline` in Module.cpp, so the read is repeated rather than shared.
- **The offset is always set by the time CompileBlock runs.** ProcessInit returns STATUS_UNSUCCESSFUL when `IosTebTsdOffset` is 0 (Module.cpp:1709-1710).
- **What the slot is compared against.** It is the PEB that ntdll-unix stored when it captured the fault: build/ntdll-unix/virtual_ios.c `ios_mono_bridge_capture` reads `teb + 0x60` (the PEB), and ios_mono_bridge.h:53 says `uint64_t context; /* PEB, 0 = slot free */`. So the consumer needs the real TEB to match.

## Games
These are 64-bit Unity/Mono games where the bridge arms. The findings.json log verdicts are confirmed for these two:
- **Raft.** game-runs-2026-11-25-0299/Raft/game-log.txt:13925 "[mono-bridge] ml648 MONO ARMED".
- **R.E.P.O.** _device-logs/REPO.exe-2026-11-24_00-01-32.txt:13718 "MONO ARMED".

I could not re-read those two logs myself: the folder now holds only Raft/tls-probe-extract.txt. tModLoader and Subnautica 2 were dropped (they never arm).

The effect of a wrong TEB is inferred and unproven. The x18 read could give a missed Mono backpatch or the wrong process's slot, and a fault if x18 points at unmapped memory. Nothing in a log shows a wrong read.

## Off switch
```
env.MADEIRA_EC_MONO_TEB_TSD = 0
```
- `0` restores the old x18 read.
- `1`, or the key unset, uses the TSD slot. This is the default.
- It is read once in ARM64EC ProcessInit. Any other value keeps the default.

ConfigCatalog: **new key `MADEIRA_EC_MONO_TEB_TSD`** (ARM64EC FEX, default on). The build thread should regenerate the catalog.

## Online
wine 11.23, https://github.com/wine-mirror/wine/commit/f858e69b2 "ntdll: Use custom x18 ABI mode on ARM64 macOS". It applies on macOS only (`#ifdef __APPLE__`, dlls/ntdll/unix/signal_arm64.c). It turns the macOS 26.5 custom x18 mode on when entering PE code and off when leaving it, so x18 keeps the TEB there. Related: https://github.com/wine-mirror/wine/commit/853419aae (from the findings.json online note; I did not open it).

Upstream does not give a reliable x18 on iOS, and nothing upstream fixes the Mono bridge read. If iOS ever gets the same mode, this patch and the other TSD reads become unnecessary but stay harmless.

## Credit
None. This is Madeira's own code, mirroring IosMainImageBase and IOSLoadTEB in the same module.

## Test
- **Every ARM64EC process start** should log, next to the `[x87-ctx]` line: `[mono-teb] ml-erE011 xtajit64 tsd`, or `x18 (MADEIRA_EC_MONO_TEB_TSD=0)` with the switch off.
- **Raft and R.E.P.O.**
  1. After `[mono-bridge] ml648 MONO ARMED`, look for `[mono-bridge] ml648 PENDING ...` and then `ACTIVATED mono backpatcher block ...` or `REJECT: ...`. IosMonoTryActivate prints these once a pending event is taken (Core.cpp:1785, :1790, :1797, :1807).
  2. Compare against a run with `MADEIRA_EC_MONO_TEB_TSD = 0`.
  3. The Raft 0xC0000005 and the R.E.P.O. black screen may or may not change. This patch is not proven to be their cause.

## Needs rebuild of
FEX (ARM64EC module, xtajit64.dll). There is no app or ntdll change.

## Clash with other pending-prs
Pending-prs that touch ARM64EC/Module.cpp or IosJitAlias.cpp:
- **Already in the 0.2.180 tree:** assert-dump, crashmailer, df-ctx, fo4-alias-*, jit-inval, pfaf-*, section-views, x87-ctx, bo3-ring-at, bo3-null-call-trace.
- **ec-thread-term-keep (batch 1):** also touches Module.cpp. Its hunks are elsewhere. This patch applies after all 12 batch-1 patches with no offset or fuzz.
