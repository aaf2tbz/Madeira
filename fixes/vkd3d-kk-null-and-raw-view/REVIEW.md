1. Compile vkd3d-proton with build/vkd3d-proton/build.sh with 0006/0007 copied into patches/ (add them to PATCHES.md).
2. 0006 makes vkd3d_bindless_build_mutable_type_list non-static (state.c) and declares it in vkd3d_private.h. Check there is no name clash.
3. 0007 adds a parameter to vkd3d_buffer_view_get_aligned_view. Both callers are updated. Grep for any other caller.
4. Test: RE4 and Detroit (regressions: both work today), then one black-screen DX12 game. Run each with the switch on and off, and compare.
