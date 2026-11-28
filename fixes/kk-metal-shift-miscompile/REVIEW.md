# Review checklist (laptop)

1. Compile: rebuild KK with build/mesa-ios/build-kosmickrisp.sh with 0012-0015 added after 0011. The msl_optimize_nir signature changed (nir_to_msl.h): every caller is updated (kk_shader.c, kk_clc.c, kosmicomp.c). Check that nothing else in our tree calls it (grep came back clean on staging/26.3 + ours).
2. 0012 adds compiler/tests/test_widen_u2u64_shifts.cpp and a meson test entry. If tests are off for the iOS cross build, that's fine. Check that meson doesn't fail on the missing gtest.
3. 0012 reads `dynamic_buffers[0].zero` from buffer 0. The MR also makes kk_cmd_draw.c/kk_cmd_dispatch.c always bind the root table, so check that hunk landed (the line "Shaders may read buffer 0 even with nothing bound").
4. Cache: 0012 adds the workaround bits to the pipeline-cache blake3, which also keys our 0007 disk cache. 0013/0014 env switches are NOT in the key, so clear the shader cache after toggling them. Also check whether 0009 metal-archive keys on that hash.
5. Workaround number 21 sits next to our 0011 (WA 20, OOM guard). Both match upstream numbering.
6. Licence: Mesa MIT. Credit lines are in each commit message.
7. Test: one dx11 and one dx12 game from the black-screen group with and without `MESA_KK_DISABLE_WORKAROUNDS=21`, compare a screenshot and FPS (author measured -0.5% FPS).
