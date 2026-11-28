# REVIEW: pp-valve-wine-picks (6 Valve/CodeWeavers Wine fixes, from Playport's patches/wine-valve)

- Source: Playport patches/wine-valve 0103, 0117, 0129, 0111, 0099, 0017 = ValveSoftware/wine bleeding-edge commits (LGPL-2.1+ Wine code; Valve-commit ids are in each header). Credit: Valve/CodeWeavers, picked by Playport. Not BCD.
- Cameron's Nov 28 rule: Wine stays on our base; pieces from other versions may be cherry-picked. These are single-file edits.
- Checked in the cloud: each applies strictly (`git apply --check`) to our Wine tree (source zips merged; 11.22 + Madeira), in this order, together. NOT compiled, NOT run.
- 1 msi package.c: HACK, reports an older Windows version to Halo MCC's redistributable installers (Halo MCC is on our fail list; unproven it is the wall).
  2 dwrite analyzer.c: extends emoji fallback range. 3 gdi32 text.c: font linking for runs with missing glyphs (a lead for BO2 menu text missing and Zomboid garbled New Game text; unproven).
  4 ntdll heap.c: keeps more LFH block groups alive (less heap churn). 5 user32 user_main.c: kernel_callback_table has room for more entries.
  6 kernelbase loader.c: LOAD_LIBRARY_SEARCH_SYSTEM32 ignored for webservices.dll.
- No runtime off switch (stock Wine code); off = delete the patch file.
- Deliberately NOT taken: Valve's kernelbase "don't call NtFlushInstructionCache() in FlushInstructionCache()": FEX needs that call to see code changes.
- Needs: laptop compile + second review; test Halo MCC install and a font-heavy game.
