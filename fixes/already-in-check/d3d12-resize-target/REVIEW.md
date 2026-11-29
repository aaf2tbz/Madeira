# Review: d3d12-resize-target

Reviewer: non-author Claude, Nov 20 2026. Read the patch, both files (rt/a and rt/b) and the 80c2496f log. Not compiled: there is no mingw toolchain here.

## Verdict: approve with changes

The idea is right and it is built the same way as mad_swap_fullscreen_window. Wine does this too: wined3d_swapchain_state_resize_target, in windowed mode, calls SetRect, then AdjustWindowRectEx(style, FALSE, exstyle), then MoveWindow at the old position. One must-fix: the patch adds a static user32 import, which goes against its own design.

## Must-fix
1. **`SetRect(&rc, 0, 0, w, h)` is a user32 function.** windows.h declares it, so it compiles. At link time, though, it either adds a static user32.dll import to madeira_d3d12, or it fails as an undefined reference if user32 isn't on the link line. Both the code comment and the README say user32 is only looked up at the call and the imports don't change. The rest of the file never calls SetRect. Replace it with `rc.left = rc.top = 0; rc.right = (LONG)w; rc.bottom = (LONG)h;`, then run `objdump -p` / `llvm-readobj --coff-imports` on the built DLL to confirm user32 is not imported.

## Should-fix
1. **The [swap-diag] line is now wrong when the resize runs.** It always prints "a no-op, the window and the display mode keep their size". The new code comment says the line still reads "no-op" only when resize-target did not act, but the line is not conditional. Pass `resized` in and print "window resize posted" or "no-op" to match.
2. **The resize-target line has no cap.** d3d12_log is called on every ResizeTarget, while the rest of the swap-diag logging uses mad_swd_take or a counter (fullscreen-window logs `<=16 || %100`). Some games call ResizeTarget on every focus or mode event. Add the same kind of cap.
3. **README overclaims "Wine's wined3d swapchain does the same with AdjustWindowRectEx + SetWindowPos".** Wine uses MoveWindow, which is synchronous and keeps the old left/top. The patch uses SetWindowPos with SWP_NOMOVE and SWP_ASYNCWINDOWPOS. The result is the same size and position, but the size lands later. Posting it is a deliberate difference: it avoids a cross-thread SendMessage stall. Say that rather than calling it "the same".
4. **README should state the expected result.** Style 04ca0000 (caption, sysmenu, minimize box, no thick frame) gives borders of about 3/29/3/3 px, per [desktop-fit] client-px={3,29}. A 1408x648 client therefore makes a window of about 1414x680, which is taller than the 648-px desktop. The picture should go from about 370x202 pt to nearly full screen, but the title bar stays and the window still overflows or is shrunk a little. Don't let a tester expect a perfect fit. The 1920x1080 in-app workaround (or the game's borderless or fullscreen option) is still the clean path.

## Notes (checked, OK)
- When m is NULL, `resized = 0`, so m->Width is never read. rc is zero-initialised and is only logged when resized != 0.
- GWL_STYLE, GWL_EXSTYLE, RECT and the SWP_* flags are macros and types from winuser.h and windef.h through windows.h (the file already uses MONITORINFO and MONITOR_DEFAULTTOPRIMARY, so winuser.h is in). Only SetRect is a problem.
- The menu flag FALSE matches Wine. Strict Windows would pass `GetMenu(hwnd) != NULL`, but games don't have menus. That is fine.
- Thread safety: the `static LONG state` lazy init is a benign race, because every thread computes the same value. SWP_ASYNCWINDOWPOS posts to the owning thread (011c vs 00f0 in the log) and is synchronous if they are the same thread. IsWindow then SetWindowPos has the usual TOCTOU, which is harmless (SetWindowPos fails and the line says FAILED).
- Full screen stays a no-op, which matches the README. The off switch works (`MADEIRA_D3D12_RESIZE_TARGET=0` gives n == 1 and '0').
- Zero width or height is skipped. Real DXGI would use the output size for a 0 dimension, but skipping is the safe choice.
- GetWindowLongW returning LONG through getlong_fn is fine. Using GetWindowLongW rather than GetWindowLongPtrW is fine for the style values.

## Author follow-up (Nov 20)
All must-fix and should-fix items applied (see the README and the refreshed patch). Re-checked with git apply --check.

## Second review (Claude API, Nov 28 2026)
Independent pass by claude-opus-5-5 (adaptive thinking) from the patch, README/REVIEW and excerpts of the 0.2.180 source. It had no compiler and no device, so 'unproven' means not shown by the text it saw. Its source excerpts were incomplete for Wine/FEX/build files, so 'applies' claims are replaced by the real `patch --dry-run` result below.
Apply check (patch --dry-run on merged 0.2.180 tree): d3d12-resize-target.patch: FAIL:  Hunk #1 FAILED at 22435. | 1 out of 1 hunk FAILED
Verdict: DROP; off switch: present.
- BLOCKER: The whole patch is already in the 0.2.180 source. If it is applied again, git apply -3 conflicts. A forced merge would define mad_swap_resize_window twice and break the compile. Remove the folder from the build queue rather than applying it. | evidence: 0.2.180 line 22447: `static int mad_swap_resize_window(struct mad_swapchain *s, UINT w, UINT h, RECT *out_rc) {` and line 22496: `resized > 0 ? "the window's resize was posted (see the resize-target line); the display mode keeps its size"` | fix: Mark d3d12-resize-target as DROPPED/already shipped in the next-build-checklist. Make the laptop apply-all test skip it, the same way it skips ipad-test-hooks.
- note: The shipped copy differs from the patch only in the comment on `state`. 0.2.180 line 22452 reads `/* On by default: a windowed swap chain resize also sizes the target. 0 turns it off (the old no-op). ... */`. The patch has `static LONG state;   /* 0 = not read yet, 1 = on, 2 = off */` on one line. The code is identical.
- note: The off switch exists but is narrow. Only a value of exactly "0" disables it: `(n == 1 && v[0] == '0') ? 2 : 1`. Values like "false" or "off" leave it on. This is the default-on behaviour already in 0.2.180.
- note: The README's own must-fix (avoid a static user32 import from SetRect) is satisfied in the shipped code: `rc.left = 0; rc.top = 0; rc.right = (LONG)w; rc.bottom = (LONG)h;   /* not SetRect: user32 is only looked up */`. Whether the built DLL really has no user32 import (objdump -p) is unproven.
- note: Correctness is fine as shipped. The function returns 0 when `m` is NULL: `int resized = m ? mad_swap_resize_window(...) : 0;`, so `m->Width` is not dereferenced. The resize-target log is capped: `InterlockedIncrement(&rt_logs) <= 16`. When the failure happens before AdjustWindowRectEx, the FAILED line prints `window 0x0`, because rc stays `{0,0,0,0}`. This is only cosmetic.
- note: Effect on the golden games is unproven. Whether Black Ops 3 or Overwatch 2 go through madeira-d3d12 swap_ResizeTarget on a windowed swapchain cannot be seen from these excerpts. Since this is already the 0.2.180 default, any regression would already show up in 0.2.180 golden runs.
- note: A ConfigCatalog entry for MADEIRA_D3D12_RESIZE_TARGET, a test, and a device test for RE Village are all unproven or missing per the README: 'Not built, not device-tested'. Check the catalog separately. This is not a reason to re-apply the patch.
- conflict: madeira_d3d12.c is shared with cyberpunk-newbuffer-probe and d3d12-residency-noop. Because this code is already in 0.2.180, there is no hunk overlap from this folder. Those patches must be built against the 0.2.180 text that includes lines 22438-22504.
- conflict: The README says it 'Stacks on d3d12-swap-factory'. Whether that patch is also already present in 0.2.180 is unproven. If it is, it should be dropped from the queue too.
