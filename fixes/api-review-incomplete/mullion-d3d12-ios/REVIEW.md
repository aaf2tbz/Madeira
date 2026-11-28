# REVIEW: mullion-d3d12-ios

- License: Mullion LGPL-2.1+ (its DXMT-derived files MIT). Copy allowed with credit (rule 5). Patches 0001-0003
  are ours under Mullion's license. LGPL: we ship Mullion's DLLs and a prelinked object inside the app; the
  patched source must be published with the build that carries it (source zip already goes with builds).
  No BCD code. No AGPL files.
- Off switches: per-game `d3d12 = mullion` (default off); build flag MADEIRA_MULLION=1 (default off);
  env MADEIRA_MULLION_GPU_CORES (core-count guess, default 4).
- Symbol isolation: Mullion's unix side is one ld -r object with only its two tables global (build.sh checks
  with nm). ObjC classes renamed on iOS. PE winemetal renamed mlnmetal.dll (build-pe.sh checks imports).
- Checked in the cloud: both Mullion patches apply to 11e77a8 in order; the Madeira patch reverse-applies to
  the 0.2.96 source it was made from; both shell scripts pass bash -n; triangle12.c compiles with mingw-w64.
- NOT checked: any iOS compile, the meson PE build, the link, anything on device. Whether Mullion's PE side
  makes Mac-only assumptions (it reads the OS version: iOS 26/27 is read as macOS 26/27): unproven.
- Known gaps: no 32-bit (Mullion D3D12 is 64-bit only); Madeira's present-size fix (ml1140) is not ported
  (it is off for 64-bit callers in our DXMT anyway); no Library UI picker entry (config line only).
- Second review: see below.

## Second review (Nov 23, separate reviewer, read-only, not compiled): PASS with fixes. All 6 fixed:
1. GPU core default 10 could make "all at once" dispatch parts too big on 5-6 core GPUs (spin forever):
   now 4 (lower is safe). 2. build.sh failed on a 2nd run (untracked mullion_ios.h): git clean -fdq added.
3. build/dxmt-ios refresh copies its own libdxmt_combined.a over the app's and would drop Mullion's member:
   build.sh now adds it to both. 4. Mullion's wow64 table is upstream WoW64: 32-bit callers now refused
   (funcs_wow64 = NULL). 5. Stale Mullion links into a non-ARM64EC session: all six names cleaned.
6. build-pe.sh now always reconfigures. Reviewer also confirmed: no macOS-only API outside !TARGET_OS_IOS,
   #if blocks balance, availability mappings sane, class/table isolation complete, triangle12.c API use correct.

## Second review (Claude API, Nov 28 2026)
Independent pass by claude-opus-5-5 (adaptive thinking) from the patch, README/REVIEW and excerpts of the 0.2.180 source. It had no compiler and no device, so 'unproven' means not shown by the text it saw. Its source excerpts were incomplete for Wine/FEX/build files, so 'applies' claims are replaced by the real `patch --dry-run` result below.
Apply check (patch --dry-run on merged 0.2.180 tree): build/mullion-ios/patches/0001-winemetal-unix-build-for-iOS-Madeira.patch: FAIL:  can't find file to patch at input line 17 | can't find file to patch at input line 61; build/mullion-ios/patches/0002-meson-winemetal_name-and-build_unix_side-options-Mad.patch: FAIL:  can't find file to patch at input line 19 | can't find file to patch at input line 33 | can't find file to patch at input line 47 | can't find file to patch at input line 59 | can't find file to patch at input line 75; patches/madeira/0001-d3d12-mullion-lane.patch: p1 OK
Verdict: INCOMPLETE (model ran out of output tokens; partial text below, unverified).
```json
{
  "verdict": "FIX_FIRST",
  "applies_to_0_2_180": "unproven",
  "off_switch": "present",
  "blockers": [
    {
      "what": "It is not shown that the Madeira patch applies to 0.2.180. None of the touched Madeira files were in the excerpts. The author says it was made from, and only reverse-applied to, 0.2.96. The cache.c excerpt is vkd3d's, not Mullion's, so it proves nothing about the Mullion patches.",
      "evidence": "\"the Madeira patch reverse-applies to the 0.2.96 source it was made from\" / \"### build/ntdll-unix/virtual_ios.c: NOT FOUND in 0.2.180 source\" / \"### wine/libs/vkd3d/libs/vkd3d/cache.c\"",
      "fix": "Have the laptop apply-all job run `git apply --check` of patches/madeira/0001-d3d12-mullion-lane.patch against clean 0.2.180. It must confirm the madeira_setup_vulkan(...) call site, the load_builtin_unixlib winemetal branch and the build.sh VULKAN_FLAGS block. Also wait for the dropped-work RESULT.md: IN or MISSING for mullion-d3d12-ios."
    },
    {
      "what": "Nothing has been compiled for iOS, linked or run on a device. The meson PE build is also unbuilt. The patch adds about 200 @available and API_AVAILABLE edits plus new iOS-only code paths.",
      "evidence": "\"NOT checked: any iOS compile, the meson PE build, the link, anything on device.\"",
      "fix": "Build with MADEIRA_MULLION=1 and with it unset; both must succeed. Run the nm check in build.sh. Run triangle12 on device before queueing."
    },
    {
      "what": "No config catalog entries for the new keys. The patch adds the per-game key `d3d12 = mullion` and env MADEIRA_MULLION_GPU_CORES, and no gen-config-catalog or ConfigCatalog hunk exists.",
      "evidence": "\"if (!madeira_cfg_get(\"d3d12\", v, sizeof v) || strcasecmp(v, \"mullion\")) return;\" / \"const char *cores = getenv(\"MADEIRA_MULLION_GPU_CORES\");\" / \"no Library UI picker entry (config line only)\"",
      "fix": "Add catalog entries for d3d12=mullion and MADEIRA_MULLION_GPU_CORES, both default off/4, with experimental and x64-only notes. Include them in the apply-all duplicate-key check."
    }
  ],
  "notes": [
    "Off switches look safe for BO3/OW2. The lane needs a per-game key plus the build flag: \"if [ \\\"${MADEIRA_MULLION:-0}\\\" = 1 ]\". The virtual_ios.c branch is #ifdef MADEIRA_MULLION and is matched only on \"mlnmetal\", so the DXMT winemetal path is untouched.",
    "The cleanup loop runs in every session, including the goldens. It removes only links whose target contai
