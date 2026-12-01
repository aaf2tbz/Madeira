# 183 source extract: Wine iOS mouse + raw input (for the Batman thread)

**Source:** 0.2.183 as the PC built it: the laptop's 36-step 183 tree, commit 4bbb36c0 (0.2.182 + apply-delta-0.2.183.sh steps 1-36). fix/build-0.2.183 has step 37 on top; step 37 does not touch these files.
**Files:** full and unmodified. Each file name is its path with `/` turned into `_`. About 1 MB in all.

## The path of a tap (what happens in order)
1. **App, Swift** (`app_Madeira_ContentView.swift`):
   - `postSurfaceTouchDown` (~line 790) calls `winios_post_touch_down(x, y)`. When a hardware mouse owns relative motion, it calls `postSurfacePointer(x, y, F_MOVE|F_LDOWN|F_ABS)` instead.
   - `tapClick` (~421) sends a down then an up, both through `postSurfacePointer(..., F_ABS)`.
   - `[direct-relative-touch]` (~780) sends finger deltas as `postSurfacePointer(ix, iy, F_MOVE)`, which is relative.
   - The touch-mouse mode is chosen ~110 (`env.MADEIRA_TOUCH_MOUSE`).
2. **App, ObjC** (`app_Madeira_Winios_Winios.m`):
   - `winios_post_touch_down` (940) pushes one event: `MOUSEEVENTF_MOVE | MOUSEEVENTF_LEFTDOWN | MOUSEEVENTF_ABSOLUTE`. **The move and the press are a single absolute event.**
   - `winios_post_touch_move` (946) and `winios_post_touch_up` (955) work the same way.
   - `winios_pointer` (2943) is the generic entry: any flags, and it also moves the drawn cursor.
   - All of these go through `winios_q_push_ev` (922) into a queue.
   - `winios_drain_input` (969, called from `winios_pProcessEvents` 1009) calls `winios_drv_post_mouse(x, y, flags, data, NULL)` for each event.
   - `Winios.h` declares the functions Swift calls.
3. **win32u unix** (`build_win32u-unix_driver_ios.c`): `winios_drv_post_mouse` (149) builds an `INPUT{type=MOUSE}` and calls `NtUserSendHardwareInput`. That is upstream `wine/dlls/win32u/input.c:744`, unchanged since 0.2.180, so it is not copied here.
4. **wineserver** (`build_wineserver_queue_ios.c`, the iOS copy of server/queue.c; build.sh uses it instead of queue.c):
   - `queue_mouse_message` (2265) turns the hardware input into the legacy messages (WM_MOUSEMOVE / WM_LBUTTONDOWN).
   - Through `queue_rawinput_message` (2165) and `rawmouse_init` (2041), it builds the **WM_INPUT RAWMOUSE** packet: usFlags absolute vs relative, lLastX/lLastY, usButtonFlags.
   - **This is where an absolute MOVE+DOWN becomes one raw packet**, carrying both the button flags and the position.
5. **win32u unix, the receiver** (`build_win32u-unix_message_ios.c`):
   - Around line 2988, WM_INPUT is handled. The `[rawinput-probe]` logs the first 60 mouse packets (usFlags, usButtonFlags, lLastX/Y).
   - It then calls `process_rawinput_message` (`wine_dlls_win32u_rawinput.c:590`, upstream, unchanged since 0.2.180).

## Changed since 0.2.180 (the cloud's copy)
- **Changed:** ContentView.swift, message_ios.c, queue_ios.c.
- **Same as 0.2.180:** driver_ios.c, Winios.m, Winios.h, rawinput.c and input.c. The first four are copied anyway, for one consistent set.

## Not included (they also post mouse events)
- HardwareInput.swift: hardware mouse and trackpad, plus the 182 scroll path.
- GestureZones.swift and PadKeyboardMouse.swift: pad-as-mouse.
- SavesAndShortcuts.swift: macro taps.
- All of them use `winios_pointer` or `winios_post_touch_*`. Ask if the fix needs them.
