# RESULT: pp-fork-wine-picks

Checked on the Linux laptop against 0.2.180-og.

## Compile
All 11 apply in order with `patch -p1` in wine/ (0001 offsets 101/153, 0003 fuzz 1 offset 178 at the right DSOUND_PerformMix line, 0010 offset 58). 0005 needs 0004 first and 0008 needs 0006 first (they fail alone). Also clean in the all-fixes test after pp-valve-wine-picks, pp-unix-fixes, msvcr-mixed-builtin (ntdll/loader.c) and arm64ec-acquire-release (winnt.h): no shared files. Not compiled (Wine is not configured here; d3d11.h etc. are widl-generated).

## Review (per patch)
- 0001 unwind/__C_specific_handler (BG3): PASS. Same helper in msvcrt except.c and ntdll unwind.c (x64 and arm64 copies). Target check now runs before the "skip __except records" test, matching split records by HandlerAddress+JumpTarget; the TargetIp path keeps calling only termination handlers (`else if (!JumpTarget)`). Changes SEH unwinding for every program: run a SEH-heavy game, as REVIEW says.
- 0002 CreateRemoteThreadEx wait (i386 only): PASS. Up to ~1 s, only for the current process, returns on any query error.
- 0003 dsound 6 periods (i386 only): PASS. Both the mixer cap and the device buffer length use the same define; +30 ms latency for 32-bit games.
- 0004 D3DX11CreateShaderResourceViewFromMemory: PASS. Uses the existing create_texture, releases the texture, sets *hresult.
- 0005 / 0007 MESSAGE logs on texture-load failure: PASS (logs only; reads the DDS header only after size checks).
- 0006 / 0008 BC7 in d3dx: PASS. I checked that the d3dx pixel-format table stays in enum order (60 = 60; get_format_info indexes by enum). Copies BC7 blocks, no decode.
- 0009 spatial audio silent buffer: PASS.
- 0010 NtSystemRoot: FAIL as written, INERT. It patches wine/server/mapping.c, but Madeira's wineserver is built from build/wineserver/mapping_ios.c (build/wineserver/build.sh:79 "mapping:$BUILD_DIR/mapping_ios.c"). The same code is there (create_user_data_mapping, mapping_ios.c:1715) but with a second mmap path (fixed-address retry loop), so a port must set NtSystemRoot after both. Our NtSystemRoot is indeed empty (only wineboot.c fills it).
- 0011 IAudioClient3 40 ms: PASS WITH NOTE. default = min = max period raised to 40 ms; GetCurrentSharedModeEnginePeriod reports the same. Off: MADEIRA_PP_OFF containing "audioclient3-period" or "all" (substring match; a value of 64+ chars counts as on).


## Wine PE compile (2026-11-29T04:36Z, laptop)
Syntax-only compile with llvm-mingw clang (Wine's own headers, widl-generated COM headers; script ~/madeira-laptop-tools/pe.sh), each file before and after the patch on 0.2.180-og.
IN: all 11 apply in order (0001 offsets 101/153, 0003 fuzz 1). Every PE file compiles on x86_64, arm64ec, i686 with no errors and no new warnings: msvcrt/except.c, ntdll/unwind.c, kernelbase/thread.c, dsound/mixer.c + primary.c, d3dx9_36/d3dx_helpers.c, d3dx10_43 + d3dx11_43/texture.c, mmdevapi/client.c + spatialaudio.c. 0010 (server/mapping.c) is not PE and stays INERT (we build build/wineserver/mapping_ios.c), as reported before.
