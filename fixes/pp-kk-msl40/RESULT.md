# RESULT: pp-kk-msl40

Checked on the Linux laptop against 0.2.180-og.

## Compile
Applies on 26.3.1 + our 9 (git apply, offset -61, no fuzz) and in the KK order (position 0018, offset -56): the context matched, only the line number moved, so I did not change the patch. getenv: <stdlib.h> is included (kk_physical_device.c:24). Declarations after statements are fine (C11; Mesa's meson has no -Wdeclaration-after-statement). Not compiled.

## Review: PASS WITH NOTES
- MSL 4.0 on iOS 27 unless MADEIRA_KK_MSL41=1 (exactly "1").
- REVIEW says "cache key already includes the language version": NOT in our tree. Our pipelineCacheUUID is the build SHA (plus disabled_workarounds once kk-metal-shift-miscompile is in), not msl_version. So flipping MADEIRA_KK_MSL41 can reuse shaders from the disk cache / metal archive made under the other version. Add msl_version to the blake3 in kk_physical_device_init_pipeline_cache, or say "clear the shader cache after switching".
- shaderSharedFloat32AtomicAdd is now false on iOS 27 (kk_physical_device.c:514). In the patched DXVK/vkd3d-proton sources I have: not checked yet; grep before shipping.
- Order: 0018 (see fix/kk-metal-shift-miscompile RESULT.md).
