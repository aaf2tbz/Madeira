# REVIEW: d3d12-dual-src-fallback (author notes; second review NOT done)
- Patch adds 3 static helpers + one block in mad_pso_realize after the first build fails. No change when the build succeeds or when no colour attachment has Source1 factors.
- Check: WMTRenderPipelineInfo.colors has 8 entries (loop uses 8, as the PSO loop at ~19466 does); `blending_enabled` field name; `mad_cfg_int_pe` declared before line 6245 (used at 3406); p->blend is char[400] and always set (RT loop); `err2` handle needs no release (same as mad_log_nserror use).
- Risk: Source1 read as 0 changes blending of a pipeline that was previously skipped entirely, so it can only add draws. If the PS does write o1 but the build failed for another reason, the retry still fails and the log says "still failed".
- Not compiled. Laptop compile check required.
