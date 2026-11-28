# RESULT: mullion-d3d12-ios

Checked on the Linux laptop against 0.2.180-og.

The Madeira side (patches/madeira/0001-d3d12-mullion-lane.patch: WineProcessBridge.m, build/ntdll-unix/build.sh, virtual_ios.c) applies cleanly to 0.2.180. Not compiled: the Mullion source (github.com/dttdrv/mullion rev 11e77a8) is not on the laptop (download needs Cameron's yes), and the ntdll iOS side needs the Mac's config.h.
Review: PASS AS OPT-IN (not read line by line): only `d3d12 = mullion` in a game's config selects it, and ntdll binds its tables only when built with MADEIRA_MULLION=1; default builds change nothing. A whole second D3D12 path (LGPL-2.1+ / MIT): keep it out of a release until the triangle proof runs on a device.
