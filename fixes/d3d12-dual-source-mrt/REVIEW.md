# REVIEW d3d12-dual-source-mrt
Status: author's own check only (Sonnet thread, Nov 28). NEEDS an independent second review and a compile before a build.
- `git apply --check` on a clean 0.2.180 copy passes.
- Check: `desc` in scope at both use sites (device_CreateGraphicsPipelineState_impl; read, not compiled); `mad_cfg_int_pe` declared above line 18600 (declared at 993); the C99 declaration after a statement in the RT loop block.
