# delphi-x87 — full x87 for 32-bit Delphi programs (BD2StarterSetup garbled strings)

Patch: delphi-x87-1.patch (patch -p1 from the Madeira source root; dry-run OK on 0.2.180 app/Madeira/Library.swift). Swift only, one file. NOT compiled (no Swift toolchain here): needs laptop typecheck.

Problem: BD2StarterSetup.exe (official NeoWiz Delphi installer) showed "Hile not fpund" / "Path not fpund." and loaded `D:\windows\systdm32\thell320dll.dll`. Cause (device-confirmed on the iPad, run6-x87full): Delphi System.Move copies with `fild qword` / `fistp qword`; FEX's reduced-precision x87 (default for 32-bit, see Library.swift reducedX87 comment, ml950) rounds the 64-bit chunk through a double, changing low bits. With env.FEX_X87REDUCEDPRECISION = 0 in the game's config the box is gone and setup installs and exits 0.

Fix: when the x87 choice is Automatic and the program is a 32-bit PE whose first 24 MB contain Delphi's Move loop bytes `DF 28 DF 68 08 DF 68 10 DF 68 18` (found in the BD2 exe at file offset 0x2d9c), export FEX_X87REDUCEDPRECISION=0 for that launch (children inherit it). Logs `[delphi-x87] <exe> is a 32-bit Delphi program: full x87 for it`.

Off switch: env.MADEIRA_DELPHI_X87 = 0 in madeira.cfg. A game's own x87 choice (Reduced or Full) or its own env.FEX_X87REDUCEDPRECISION line still wins.
Cost: Delphi 32-bit programs run the slower full-precision path (only those; no other game changes).
Not tested on device as code (the run6 test used the config line, which this patch sets). Needs: laptop typecheck + independent second review.
