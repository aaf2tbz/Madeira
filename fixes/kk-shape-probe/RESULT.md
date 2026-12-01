# RESULT: kk-shape-probe (laptop, Dec 1)

**Compile: PASS. Review: PASS WITH NOTES.** Diagnostic only, off by default (env.MADEIRA_KK_SHAPE_PROBE = 1).

## Place in the KK order: 0034 (last)
- The one KK order is the one in the 183 tree: build/mesa-ios/patches/kosmickrisp-ios-0001 ... 0033 (0010 archive-cap, 0011 os-page-size-alignment, 0012 oom-guard-2, 0013 position-float4, 0014-0033 Playport pack and the later KK fixes).
- So this probe is **kosmickrisp-ios-0034-shape-probe.patch** (here). Its old 0011 name clashed with 0011 os-page-size-alignment.
- It touches only src/kosmickrisp/bridge/mtl_compiler.m. Of 0001-0033, only 0009 and 0010 touch that file. It applies with --fuzz=0 after all 33.

## Compile
- Mesa 26.3.1 KosmicKrisp for iOS arm64, on the laptop (xtool SDK, clang 21).
- mtl_compiler.m with 0001-0010 + the probe: 0 warnings, 0 errors (0 / 0 before). libvulkan_kosmickrisp.dylib links.
- The laptop's Mesa tree was put back afterwards.

## Second review (independent, read-only): PASS WITH NOTES
- Off: one cached getenv, one branch per compile.
- Threads: all shared state is under one mutex. Library pointers are only compared, never followed. No crash path.
- Memory: the file is MRC (no -fobjc-arc). The probe adds no retain or release.
- **Fixed by the laptop (should-fix 1):** archive-flush time was counted as compile time. When MADEIRA_KK_METAL_ARCHIVE=1, kk_arch_note can write the archive to disk. The pipeline end time is now taken before kk_arch_note.
- **Fixed by the laptop (should-fix 2):** mach_host_self() leaked one send-right reference per line (6 a minute). The port is now taken once and kept in a static.
- Notes left:
  - Bucket and slowest-5 totals add up from the start; the CPU numbers cover only the last 10 s.
  - Depth-only pipelines (no fragment shader) and other descriptor types report 0 bytes, so they land in the <20KB bucket.
  - Compute pipelines are not measured.
  - The line is several fprintf calls, so other threads' output can land inside it.
  - The mutex is held while printing (under 1 ms every 10 s).
  - Use it with the archive switch off, as PR.md says.

Not device-tested.

## 2026-12-01T07:13Z renumber re-check
The renumber commit had reverted 2 review fixes; restored. Applies --fuzz=0 after 183 KK 0001-0033 (mtl_compiler.m context unchanged). Earlier compile PASS (0 warnings) stands for this text.

## 2026-12-01T22:26Z in 184 as step 14
KosmicKrisp built for iOS on the laptop with 183's KK 0001-0033 + 0034: links, 0 warnings in mtl_compiler.m. Catalog entry env.MADEIRA_KK_SHAPE_PROBE (default 0).
