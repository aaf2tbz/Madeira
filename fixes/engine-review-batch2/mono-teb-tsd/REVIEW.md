# mono-teb-tsd review

## Self-review
- **Read:**
  - ARM64EC/IosJitAlias.cpp:26-160, 240-310 and 670-715, plus the extern "C" block bounds (:167-739)
  - ARM64EC/Module.cpp:115-135, 296-340, 1695-1715 and 1825-1890
  - WOW64/IosMonoBridge.cpp:100-150
  - Arm64Emitter.cpp:34 (`extern "C" uint32_t IosTebTsdOffset = 0;`)
  - build/ntdll-unix/virtual_ios.c, the capture function (context from teb+0x60)
- **Linkage.**
  - The new flag `IosMonoTebTsd` is defined inside IosJitAlias.cpp's existing `extern "C" {` block, so it gets C linkage.
  - Module.cpp declares it `extern "C" volatile int` at namespace scope, next to IosAliasCap, for the reason given in Module.cpp:118-121.
  - The new `extern uint32_t IosTebTsdOffset;` sits in the same extern "C" block. It matches the existing declaration at :682.
- **Applies cleanly:** yes. `patch -p1 --dry-run` on pristine copies of both files gives no offset or fuzz. It also applies on top of all 12 batch-1 patches (ec-thread-term-keep also touches Module.cpp) with no offset or fuzz.
- **Host check:**
  - I extracted the patched `ios_fex_mono_take_pending` (with stub `_TEB`, bridge struct and `NtCurrentTeb`) and the patched ProcessInit lines (LogMan replaced by printf) into two files.
  - Both compiled with `clang++ --target=aarch64-linux-gnu -std=c++20 -Wall -Wextra -O2 -c` with no warnings.
  - `nm` shows the C symbol `IosMonoTebTsd` defined in one file and referenced unmangled from the other. The object code contains `mrs x9, TPIDRRO_EL0`.
- **Not checked:** the full file under the mingw arm64ec toolchain, and any device run.

## Laptop compile: pending

## Second review: pending
