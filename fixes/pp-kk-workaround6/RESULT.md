KEEP

# RESULT: pp-kk-workaround6

Checked on the Linux laptop against 0.2.180-og.

Our Mesa 26.3.1 HAS the block: kk_parse_environment_options, `if (ns_is_os_version_at_least(27, 0, 0)) { /* 1-6 */ disabled_workarounds |= BITFIELD64_MASK(7); ...` (without upstream main's `&& !KK_DEBUG(OS26_WORKAROUNDS)`). So on iOS 27 workaround 6 is off today: KEEP.

## Compile: FAIL as written (does not apply), PORTED
- On 26.3.1 + our 9: kk_physical_device.c both hunks REJECT (our pipeline-cache function has no disabled_workarounds blake3 line; the OS-27 `if` differs); kk_physical_device.h fuzz 2; kk_shader.c offset -139 (fine).
- I ported it for the KK stack position 0019 (after kk-metal-shift-miscompile 0012-0015 + pp-kk-msl40): `kosmickrisp-ios-0019-workaround6-ios27.patch` in this folder (same change, same credit; the cache-key line goes after 0014's wa21_widen_form line, which only exists with kk-metal-shift-miscompile). Applies on that stack, and the Playport pack still applies after it. Not compiled.
- TARGET_OS_IPHONE: kk_physical_device.c does not include TargetConditionals.h itself; I checked with the iOS SDK that <stdio.h>/<stdlib.h>/<string.h> (which it includes) define TARGET_OS_IPHONE, so the #if is not silently false.

## Review: PASS WITH NOTES
- Keeps WA6 for vertex/compute on iOS 27, not fragment. MESA_KK_DISABLE_WORKAROUNDS=6 turns it off (read before the block). `MESA_KK_DEBUG=os26_workarounds` (REVIEW's other off) does NOT exist in our tree.
- Without kk-metal-shift-miscompile the cache key is the build SHA only, so the cache-key line has nowhere to go; then switching it by env can reuse stale shaders (pre-existing).
- Order: see fix/kk-metal-shift-miscompile RESULT.md.
