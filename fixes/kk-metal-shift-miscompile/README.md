# KosmicKrisp: three unmerged Mesa MR fixes (Metal shift miscompile, empty buffer view, NaN bits)

Online: https://gitlab.freedesktop.org/mesa/mesa/-/merge_requests/46565 , https://gitlab.freedesktop.org/mesa/mesa/-/merge_requests/45933 , https://gitlab.freedesktop.org/mesa/mesa/-/merge_requests/46688 (read Nov 28 2026 in Cameron's PC Chrome after he passed the freedesktop check; all three open, none merged).

Apply after kosmickrisp-ios-0001..0009 (and in any order with kk-upstream-backports 0010/0011; checked both ways with git apply --check on staging/26.3).

| Patch | From | What it fixes | Off switch |
|---|---|---|---|
| 0012-metal-shift-miscompile-wa21 | MR !46565, Sercan Firat (nivogli), MIT | Metal compiles `zext(shl i32 x, c)` in 64 bits when x has top bits set, so buffer loads read 0 and stores are dropped silently (author saw black GI shadows in Enshrouded, Apple FB25499479). Workaround XORs the 32-bit base with an opaque zero from the root table. Pipeline-cache hash now includes the workaround bits. | `MESA_KK_DISABLE_WORKAROUNDS=21` (upstream's own), `MESA_KK_WA21_FORM=widen` for the other form |
| 0013-empty-buffer-view | MR !45933, willieabrams, MIT | A texel buffer view with VK_WHOLE_SIZE and less than one texel left aborts inside Metal's texture descriptor validation. Now it gets a null descriptor. | `MADEIRA_KK_EMPTY_VIEW=0` (added in 0015) |
| 0014-nan-constant-bits | MR !46688, Nicolas Gonzalez (Gonic0), MIT | NaN constants were printed as the MSL `NAN` literal, so a 0xffffffff sentinel used as raw bits changed value and integer compares went the wrong way. Now printed as exact bits. | `MADEIRA_KK_NAN_BITS=0` (added in 0015) |
| 0015-madeira-off-switches | ours | the two env switches above | |

Port changes: the docs/workarounds.rst hunk of !46565 dropped (our tree has no docs dir); three context-only hunks of !46565 re-placed by hand (kk_physical_device.h/.c settings, kk_shader.c msl_optimize_nir call). The upstream diff is kept as upstream-mr-46565.diff. combined-0012-0015.diff is the whole result.

Which of our games: unproven. No log line ties them to a game yet. 0012 matches the shape of our black-screen group (R.E.P.O., DRG, Grounded, Elden Ring: draws that read 0); a grep of logs/ for Metal texture-width validation aborts found nothing for 0013.
