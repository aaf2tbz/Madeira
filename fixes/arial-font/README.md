# arial-font (RimWorld blank menu text; maybe Batman AA launcher, Zomboid unchecked)

Status: CODED Nov 26, not compiled (no Xcode here), not built. Needs bundled assets (below) before it does anything.

## Proof (device, 0.2.101, iPad, RimWorld, via the iPad thread)
- Blank run: `[fonts] ml2330 font_init pid 0020: 5 families, 6 faces` (prefix: tahoma, tahomabd and bitmap fonts, no Arial).
- Test 1: Liberation Sans as arial.ttf + HKCU Replacement "Arial"="Liberation Sans": still blank.
- Test 2: Liberation Sans/Bold renamed with fonttools to family "Arial" (ps ArialMT / Arial-BoldMT): menu text shows (Tutorial, New colony, Load game, Options...). Log `6 families, 8 faces`.
- Test 3: registry only ("Arial (TrueType)" -> tahoma.ttf, Replacement Arial=Tahoma): blank again, `5 families, 6 faces`, values were not rewritten.
- Cause: no installed font whose own family name is "Arial". Online: Steam thread "No text on the game, anywhere" (Linux user: Arial via winetricks fixed it); no Wine/DXMT/Proton PR found.

## Change
app/Madeira/WineProcessBridge.m: new madeira_arial_font_prefix(), called next to madeira_japanese_prefix (every launch). Copies Resources/fonts-arial/arial.ttf and arialbd.ttf into C:\windows\Fonts. Never touches an Arial file that is not ours (per-file marker .madeira-arial.ttf etc. holding the size we wrote). OFF SWITCH: `env.MADEIRA_ARIAL_FONT = 0` (madeira.cfg or the game's config). Default ON. Log tag [arial-font].

## Needs before the build
1. Assets in the app bundle at Resources/fonts-arial/: arial.ttf, arialbd.ttf, LICENSE (from the iPad thread: pending-prs/arial-font/assets/, arrive at end of sweep).
2. Config catalog entry for env.MADEIRA_ARIAL_FONT (gen-config-catalog.py, bool, default 1).
3. Cameron's call on the name: the files are Liberation Sans 2.1.5 (OFL, Reserved Font Name "Liberation", so a modified copy must not use that name) renamed to the family "Arial", which is a Monotype trademark. Decision card posted in the thread. Alternative without any new file: untested (Wine lists alias names in a full font enumeration).
4. Compile check on the PC. Second review DONE (REVIEW.md, one blocker fixed).

## Assets (Nov 26)
assets/renfont.py and ASSETS-INFO.md are here (Liberation 2.1.5, SHA256s listed). Binary arial.ttf/arialbd.ttf + full LICENSE arrive from the PC at end of sweep: verify the SHA256s, then place them in the app bundle at Resources/fonts-arial/. LICENSE names Reserved Font Names "Liberation", "Arimo", "Tinos", "Cousine": the renamed fonts use none of them as a family name, but ship the LICENSE and keep the copyright strings as they are.
