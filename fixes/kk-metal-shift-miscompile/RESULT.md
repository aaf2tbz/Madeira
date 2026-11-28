# RESULT: kk-metal-shift-miscompile

Checked on the Linux laptop against 0.2.180-og.

## Compile
0012-0015 apply cleanly (git apply) on the real Mesa 26.3.1 + our 9, and in the order below with the other KK branches. Not compiled (no meson/mako here).
REVIEW items: msl_optimize_nir's new signature (nir, disabled_workarounds, ...): every caller is updated (kosmicomp.c, clc/kk_clc.c, vulkan/kk_shader.c; no other caller in the tree). New meson gtest (compiler/tests/test_widen_u2u64_shifts.cpp) is inside `if with_tests`; our build passes -Dbuild-tests=false, so it is not built. Cache key: 0012 adds disabled_workarounds and wa21_widen_form to the pipeline-cache blake3. GOOD, because our 26.3.1 key was the build SHA only (env switches like MESA_KK_DISABLE_WORKAROUNDS could reuse shaders cached under other settings).
README says "our tree has no docs dir": the 26.3.1 tarball does have docs/drivers/kosmickrisp/workarounds.rst (pp-kk-workaround6 edits it). The dropped docs hunk could go back.

## Review: PASS WITH NOTES
- 0012 WA21: changes every shader with the zext-shift pattern (opaque-zero XOR from the root table); off MESA_KK_DISABLE_WORKAROUNDS=21, or MESA_KK_WA21_FORM=widen for the other form. Unproven for our games.
- 0013 empty view: elements == 0 gives a null view and returns early, before Playport 0012's unsupported-format refusal; no conflict in meaning. Off MADEIRA_KK_EMPTY_VIEW=0.
- 0014 NaN bits: off MADEIRA_KK_NAN_BITS=0 (cache key does not include it: clear the shader cache after switching, as the comment says).
- Clash: kk_buffer_view.c with kk-playport-pack 0012 (includes only; see order).

## One KK order for everything queued (tested: real mesa-26.3.1 + our 0001-0009, then these with `patch -p1 --forward` as build-kosmickrisp.sh does)
| new name | from |
|---|---|
| 0010-archive-cap | kk-archive-cap |
| 0011-os-page-size-alignment | kk-upstream-backports 0010 |
| 0012-oom-kernel-panic-guard | kk-upstream-backports 0011 |
| 0013-position-float4 | kk-position-float4 |
| 0014-metal-shift-miscompile-wa21 | kk-metal-shift-miscompile 0012 |
| 0015-empty-buffer-view | kk-metal-shift-miscompile 0013 |
| 0016-nan-constant-bits | kk-metal-shift-miscompile 0014 |
| 0017-madeira-off-switches | kk-metal-shift-miscompile 0015 |
| 0018-msl40 | pp-kk-msl40 |
| 0019-workaround6-ios27 | pp-kk-workaround6 (PORTED by the laptop, see that branch) |
| 0020..0033 | kk-playport-pack 0001..0014 |
All apply in this order, no rejects. One fuzz: Playport 0012 (texel-buffer refuse) lands with fuzz 2 at the kk_buffer_view.c includes, because 0017 adds an include there (`git apply` refuses it; refresh its context when renaming). The original pp-kk-workaround6 patch does NOT apply anywhere on our tree (see its RESULT).

## Plan review (PLAN-kk-atomics64.md)
- Agree with A (backport Hadron's split patches onto 26.3.1) over B (Mesa main), and with one contention answer (athei's arena size, one of the two lock designs).
- Step 2 says "compile-check on the laptop": the laptop cannot compile Mesa today (no meson, mako, or the generated headers). That needs installs (Cameron's yes) or the PC/Mac build.
- Before any code: prove the need with a log line (vkd3d's SM 6.6 gate on shaderBufferInt64Atomics for Subnautica 2; nothing yet for DRG).
- Native path: Metal has 64-bit atomic min/max only (atomic_ulong, newer families), not add/exchange: the spin-lock pass is needed for most ops anyway. Check the family at runtime as you say.
- "0001-0015" in the plan will be renumbered (see the order above).
- Hadron's patches are LLM-generated: review them line by line; test on iPad first (GPU hang -> timeout) as planned.
