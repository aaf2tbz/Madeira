# REVIEW: kk-metal-archive
- License: Mesa MIT; code is ours (MIT). Uses only Apple public API. No BCD code, no AGPL.
- Off switch: env.MADEIRA_KK_METAL_ARCHIVE unset (default) or anything but 1 = no change from upstream.
- Risks for the reviewer: not compiled; ObjC API names unverified against headers; thread-safety of per-thread compiler/serializer
  (pthread key, destructor flush); flush cost; archive folder growth (max 256 files opened, no deletion of old ones except corrupt).
- Second review: done (Nov 24, separate reviewer, read-only, not compiled). Ownership/retain-release, dispatch_once flow, atomics and
  format specifiers, and "off = identical to upstream at all 3 call sites" came out clean. Found and FIXED:
  1. Missing Metal headers -> added `#import <Metal/Metal.h>`.
  2. nil shared compiler would make every archive look corrupt and delete the cache -> kk_arch_pick returns early on nil.
  3. print gate could underflow -> now `now <= last ||`.
  4. "newest 256" was readdir order -> sorted by mtime, files past the limit are deleted.
  5. non-UTF-8 paths could throw -> checked, feature turns itself off.
  6. thread-exit flush had no autorelease pool -> wrapped in @autoreleasepool.
  7. pthread_setspecific result checked; log text fixed.
  NOT fixed / still open: GCD or idle threads that never exit lose captures since their last 30 s flush; ObjC selector names are
  from docs + reviewer memory, not headers (reviewer fairly sure of all but `[compiler device]` on MTL4Compiler: if that fails to
  compile, get the device from mtl_new_compiler instead).

## Second review (Claude API, Nov 28 2026)
Independent pass by claude-opus-5-5 (adaptive thinking) from the patch, README/REVIEW and excerpts of the 0.2.180 source. It had no compiler and no device, so 'unproven' means not shown by the text it saw. Its source excerpts were incomplete for Wine/FEX/build files, so 'applies' claims are replaced by the real `patch --dry-run` result below.
Apply check (patch --dry-run on merged 0.2.180 tree): kosmickrisp-ios-0009-metal-archive.patch: FAIL:  can't find file to patch at input line 3
Apply check inconclusive: patch path root differs from the tree (pb/, build/ or app/ prefix); the laptop apply-all test decides.
Verdict: INCOMPLETE (model ran out of output tokens; partial text below, unverified).
```json
{
  "verdict": "FIX_FIRST",
  "applies_to_0_2_180": "unproven",
  "off_switch": "present",
  "blockers": [
    {
      "what": "The patch has never been compiled, and its Metal 4 API names have not been checked against headers. The author's own REVIEW says so, and the target file is missing from the 0.2.180 excerpts, so neither the API calls nor the hunk context can be verified here.",
      "evidence": "\"Risks for the reviewer: not compiled; ObjC API names unverified against headers\" / \"src/kosmickrisp/bridge/mtl_compiler.m: NOT FOUND in 0.2.180 source\"",
      "fix": "Run the laptop apply and compile against the 0.2.180 Mesa tree. Check `[shared device]`, `newArchiveWithURL:error:`, `newPipelineDataSetSerializerWithDescriptor:`, `MTL4CompilerDescriptor.pipelineDataSetSerializer`, `MTL4CompilerTaskOptions.lookupArchives` and `serializeAsArchiveAndFlushToURL:error:` against the iOS SDK headers."
    },
    {
      "what": "kk_arch_note can read a pthread key that was never created. When the feature is on and the shared compiler is nil, kk_arch_pick returns before pthread_once runs. kk_arch_note still runs on the pipeline path, because it is called before the nil check on the pipeline. It then calls pthread_getspecific on the zero-initialised kk_arch_key, which may belong to someone else, and writes through the result as a kk_arch_thread.",
      "evidence": "\"if (!kk_arch_on() || shared == nil)\\n      return shared;\\n   pthread_once(&kk_arch_key_once, kk_arch_make_key);\" vs \"struct kk_arch_thread *t = pthread_getspecific(kk_arch_key);\\n      if (t && t->ser) {\\n         t->since_flush++;\"",
      "fix": "Either call pthread_once(&kk_arch_key_once, kk_arch_make_key) at the top of kk_arch_note, or keep a static atomic 'key ready' flag and skip the TSD lookup when it is not set."
    },
    {
      "what": "There is no config catalog entry for the new env key. The patch only touches mtl_compiler.m, and other queued patches with a new MADEIRA_* key are required to add one.",
      "evidence": "\"const char *e = getenv(\\\"MADEIRA_KK_METAL_ARCHIVE\\\");\" (only file in patch: \"--- a/src/kosmickrisp/bridge/mtl_compiler.m\")",
      "fix": "Add env.MADEIRA_KK_METAL_ARCHIVE (default off, 1 = on) to the config catalog and gen-config-catalog. Also confirm that per-game env.* values actually reach getenv in the KK process; this is unproven from the material given."
    }
  ],
  "notes": [
    "The default is safe for BO3, OW2 and every other game
