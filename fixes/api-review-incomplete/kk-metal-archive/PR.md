# KosmicKrisp: save Apple's compiled shaders (Metal 4 archive) between runs

Asked by Cameron Nov 24 ("I just don't want to wait" on Detroit shader compile; app-wide for every Vulkan game, Detroit is the test).
Thread: Get Detroit: Become Human past startup. For Mesa 26.3.1 KosmicKrisp as in 0.2.98/0.2.99 (after 0001-0008).
File: kosmickrisp-ios-0009-metal-archive.patch (touches only src/kosmickrisp/bridge/mtl_compiler.m).

## Why
0.2.99 probe on iPad: "[kk-compile] all: new 2799 avg 432.6 ms (Metal 96%) max 6485 ms ... at once max 8". Apple's Metal compiler is the
slow part (stack dumps: mtl_new_library -> AGXMetalG16G -> Metal -> libdispatch kevent wait). Our Mesa disk cache (0007) skips
SPIR-V->MSL but not this.

## What it does (ONLY when env.MADEIRA_KK_METAL_ARCHIVE = 1)
- Each compiling thread gets its own MTL4Compiler with its own MTL4PipelineDataSetSerializer (captureBinaries).
- Every 30 s per thread, and when the thread ends, it writes its captured pipelines to
  $MESA_SHADER_CACHE_DIR/kk-metal-archive/r<unix time>-t<n>.mtl4a (new file names each run: nothing is overwritten).
- At the first compile, every *.mtl4a in that folder is opened (newest limit 256) and passed as
  MTL4CompilerTaskOptions.lookupArchives to every library/pipeline compile. Files Metal can't open are deleted.
- Logs "[kk-archive] on dir=... archives opened=N" and a line every 10 s: library avg ms, pipeline avg ms, flush time/size.
  Comparing run 1 vs run 2 of Detroit answers whether it helps.

## Off switch / default
Default OFF (opt-in per game): add `env.MADEIRA_KK_METAL_ARCHIVE = 1` to Detroit's own config for the test. With it unset every
changed function behaves like upstream (shared compiler, nil options). Flip the default to ON after Detroit shows a gain and no crashes.

## BIG unknowns (honest list)
1. NOT COMPILED. No iOS SDK in the cloud. The Objective-C names come from Apple docs pages + the Apple forum post, not from headers:
   newPipelineDataSetSerializerWithDescriptor:, MTL4PipelineDataSetSerializerDescriptor.configuration,
   MTL4PipelineDataSetSerializerConfigurationCaptureBinaries, MTL4CompilerDescriptor.pipelineDataSetSerializer,
   serializeAsArchiveAndFlushToURL:error:, newArchiveWithURL:error:, MTL4CompilerTaskOptions.lookupArchives.
   If one is wrong the build fails: fix the name, don't drop the feature.
2. Apple does not say an archive hit skips the MSL-source library compile (mtl_new_library). Pipelines are looked up by function
   descriptor, which points at a library, so the library may still be compiled every run. The [kk-archive] line prints library and
   pipeline times separately so the first test shows which part is saved. If libraries stay slow, next step = cache the library
   itself (not designed yet).
3. Apple forum thread 856142: crashes when many threads capture into one serializer or flush while compiling. This patch avoids both
   (one serializer per thread, flush only between that thread's compiles) but it is untested against that bug.
4. Cost: one MTL4Compiler per compiling thread (memory), and each flush rewrites that thread's whole file (time grows). Logged.
5. Only Vulkan games on KosmicKrisp. DX11/DX9 games (DXMT) and MoltenVK don't go through this file.

## Test (Detroit, iPad or iPhone, vulkan = kosmickrisp + the line above)
Run 1: let it compile 3-4 min, close Madeira (or let it end), copy the log. Run 2: relaunch, 3-4 min, copy the log.
Look at: "[kk-archive] on ... archives opened=" (0 in run 1, >0 in run 2), pipeline avg ms and % progress run 2 vs run 1,
no crash, files in Library/Caches/.../kk-metal-archive.
