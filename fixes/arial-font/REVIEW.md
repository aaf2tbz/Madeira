# REVIEW arial-font
Verdict: second review done Nov 26 (independent reader, diff + surrounding code only, not compiled): 1 BLOCKER found and FIXED in the diff; rest OK or nits. Needs a compile check on the PC and a quick re-read of the fixed function.

Blocker (fixed): one prefix-wide marker made a real arialbd.ttf (or a real Arial installed later) get overwritten. Now ownership is per file: `.madeira-<name>` holds the size of the copy we wrote; a file is ours only while it still has that size. Copy goes to a temp file and is moved into place, so a failed copy no longer deletes our font.
Nits taken: case-insensitive match of existing Arial file; no log spam when the bundle folder is missing; copy error now logged.
Nits left: any value other than 0 counts as ON for env.MADEIRA_ARIAL_FONT (matches the style of neighbours); turning it off does not remove fonts already copied.
Not checked: compile; madeira_cfg_get declared above use (the Japanese function above already uses it); fonts-arial/ present in the bundle; prefix template has no Arial (the iPad prefix did not); iOS volume case rules.
Note: the test files already on Cameron's iPad (no marker) count as "not ours" and are left alone, which is fine, they are the same fonts.
