# nocopy-import-probe (184 list, log only, written by the laptop Dec 1)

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

## Sizes
- Static data: four `int` in the arm64ec ntdll (16 B .bss). No arrays: the ordinal text buffer is on the stack.
- No unix-side change, no vm_deallocate.
- Cost when off: one cached compare per DLL attach.

## Checks
- llvm-mingw syntax compile (pe.sh) of loader.c for arm64ec, x86_64 and i686: 0 errors. The warning set is identical to the base on arm64ec.
- The patch is against 0.2.183 + the 184 steps (fix/build-0.2.184). loader.c is untouched by 184's steps, so it also applies on 183.
- **Rebuild:** Wine PE ntdll (ARM64EC).
