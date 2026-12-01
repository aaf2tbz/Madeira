# nocopy-import-probe (184 list, log only, written by the laptop Dec 1; unix part added Dec 1 for the 04:45Z addendum)

**Off by default.** `env.MADEIRA_NOCOPY_IMPORT_PROBE = 1` turns it on (game config or madeira.cfg). It changes no behaviour.

## Why
Cyberpunk's launcher runs with MADEIRA_X64_IMAGE_NOCOPY and crashes at PocoFoundation.dll+0x27cfe. It reads address 0x4 with rcx = MSVCP140.dll+0xf5100. That is a **data import** of PocoFoundation from MSVCP140: the slot was resolved (it points into MSVCP140), but the pointer stored there was still 0. Ours already reports NULL slots (`[iat-life] ml701`, loader.c). This probe also looks at what lies behind a resolved slot.

## Where and when
- **File:** wine/dlls/ntdll/loader.c (Wine PE ntdll).
  - Not virtual_ios.c: imports are resolved by the PE loader, and the unix side never sees that step.
  - NOCOPY is marked in the unix side (VPROT_X64DATA, set by the switch or by x64-image-auto), and PE code cannot read it. So the probe covers **every pure-x64 image**: machine AMD64, no ARM64EC metadata, not a Wine builtin. That includes all NOCOPY images. The summary says whether MADEIRA_X64_IMAGE_NOCOPY = 1.
- **When:** in process_attach, right before the image's DllMain. At that point every DLL it imports from has been initialised, so a data import that is still 0 there is wrong, not just early.
- **ARM64EC build only** (that is where pure-x64 images run). The x86_64 and i686 ntdll get an empty inline function.

## Log lines (grep `[nocopy-imports]`)
```
[nocopy-imports] L"PocoFoundation.dll" DATA-ZERO MSVCP140.dll!?_Fac_tidy_reg@std@@... slotRVA=0x1a2b8 value=00006FFFF1B35100 target=L"MSVCP140.dll"+0xf5100
[nocopy-imports] L"Foo.dll" ZERO KERNEL32.dll!GetTickCount64 slotRVA=0x... value=0000000000000000 target=?+0x0
[nocopy-imports] L"Foo.dll" UNRESOLVED bar.dll!#12 slotRVA=0x... value=000000000000800C target=?+0x0
[nocopy-imports] L"PocoFoundation.dll" summary slots=412 zero=0 unresolved=0 no-module=0 data=7 data-zero=1 data-fault=0 nocopy-env=1
```
(The first three lines are examples of the format, not real output.)
- **Kinds:**
  - `ZERO`: the slot is 0.
  - `UNRESOLVED`: the slot still holds its ILT value (never bound).
  - `NO-MODULE`: the slot points outside every loaded module (allocate_stub's stub for a missing export).
  - `DATA-ZERO`: the slot points into a non-executable section of a loaded module, and the aligned 8 bytes there are 0.
  - `DATA-FAULT`: reading that target faulted. The fault is caught (__TRY) and the process goes on.
- `slotRVA` is relative to the importing image, so it matches across runs. `target` is the module and offset the slot points to; for the crash we expect `target=L"MSVCP140.dll"+0xf5100`.
- One `summary` line per pure-x64 image, even when nothing is wrong. `data` counts data imports seen.
- **Caps:** 16 slot lines per image, 64 per process, 128 summary lines.
- Only descriptors with an ILT (OriginalFirstThunk) are walked, as [iat-life] stage 2 does.

## What a result means
**Run it twice:** once with MADEIRA_X64_IMAGE_NOCOPY = 1 and once without (same game, both with the probe on), and compare. MSVCP140 exports data that starts at 0 and is filled in lazily (std::locale::id objects such as `?id@?$ctype@D@std@@2V0locale@2@A`, `_Clocptr`), so a healthy run shows some DATA-ZERO lines too. Only a line that is in the NOCOPY run and NOT in the other one matters. Also note the probe is one snapshot before PocoFoundation's DllMain; the crash may come later.
- **DATA-ZERO at MSVCP140+0xf5100 for PocoFoundation:** MSVCP140's DllMain ran but its data there is 0. Next, check what MSVCP140 is: Wine's builtin or the game's own copy, and whether it was NOCOPY-mapped.
- **No line for PocoFoundation, but the summary shows data=N:** the value was non-zero at attach time and was zeroed later. Then the next probe is a write-watch on that slot.
- **ZERO / UNRESOLVED:** an import-binding defect. [iat-life] should show it too.

## Part 2 (04:45Z addendum): does ml1245 run for NOCOPY images? (nocopy-import-probe-unix.patch)
- **File:** build/ntdll-unix/virtual_ios.c, `ios_x64_iat_bind_live_data` (ml1245; called from NtProtectVirtualMemory, the loader's IAT restore). Same switch: env.MADEIRA_NOCOPY_IMPORT_PROBE = 1.
- **Why there are 0 ml1245 lines in the NOCOPY log (from the code):** the bind first looks the importer up in `ios_jit_mappings` (the pool-copy table) and returns at once when it is not there. A NOCOPY image ([x64-image], VPROT_X64DATA) gets no pool copy, so it has no entry, and the bind returns silently before any log line. So PocoFoundation's data imports from an ARM64EC module are never pointed at the module's live pool copy. If MSVCP140 is Wine's ARM64EC builtin, its DllMain writes its pool copy and the PE copy PocoFoundation reads stays 0: that fits the crash (read of 0x4 with rcx = MSVCP140+0xf5100). **The probe confirms or rules this out.**
- **What it logs (probe on only; nothing is written, behaviour unchanged):**
  - For a protect inside a PE image that is not in the pool table: it finds the image by its headers (MZ/PE scan, at most 64 MB down, fault-safe reads, a cache of 4 images, at most 512 scans per process) and walks the IAT exactly as ml1245 would, as a dry run:
```
[nocopy-imports] ml1245 WOULD-BIND importer pe=0x... slotRVA=0x...: 0x<PE addr> -> 0x<pool addr> (data export of pe=0x...+0xf5100; PE copy holds 0x0, pool copy holds 0x...)
[nocopy-imports] ml1245 importer pe=0x... (NOT in the pool table: ml1245 returns here without binding) IAT window 0x...+0x...: N slot(s), M would bind; skipped: a no-module, b x64 target, c exec section, d same address
```
  - When it returns early for such an image: `[nocopy-imports] ml1245 importer pe=... (not in the pool table) range ...: skipped, <why>`.
  - For images in the pool table (non-NOCOPY run), the first 16 IAT windows: `[nocopy-imports] ml1245 importer pe=... IAT window ...: N slot(s), M bound; skipped: ...`.
- **Reading it:** a WOULD-BIND line for PocoFoundation with `pe=<MSVCP140>+0xf5100`, `PE copy holds 0x0` and a non-zero pool copy = the cause is found: ml1245 must also run for NOCOPY importers (a fix, next step; this is log only). `x64 target` counts instead = MSVCP140 is an x64 (game) copy, and ml1245 is not the answer.
- Caps: 64 lines for not-in-table images, 16 for in-table windows.

## Sizes
- Static data: four `int` in the arm64ec ntdll (16 B .bss). No arrays: the ordinal text buffer is on the stack.
- Unix side (part 2): five static ints and a 4-entry cache (about 84 B in ntdll-unix), no arrays in the PE ntdll; no vm_deallocate.
- Cost when off: one cached compare per DLL attach.

## Checks
- llvm-mingw syntax compile (pe.sh) of loader.c for arm64ec, x86_64 and i686: 0 errors. The warning set is identical to the base on arm64ec.
- The patch is against 0.2.183 + the 184 steps (fix/build-0.2.184). loader.c is untouched by 184's steps, so it also applies on 183.
- **Rebuild:** Wine PE ntdll (ARM64EC) for part 1, ntdll-unix for part 2.
- Part 2 compile: iOS clang syntax compile of virtual_ios.c: 0 errors, warning set identical to the base. It applies with --fuzz=0 on 183 (36/37-step) and on the 184 steps.
