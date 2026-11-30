# RESULT: cyberpunk-strip-nocopy (laptop, 2026-11-30T00:14Z; second review, independent)

**Verdict: PASS WITH NOTES**

Applied on 0.2.181 (the laptop's 181 tree) in the 22:50Z batch order, together with the other batch patches. Swift whole-app typecheck of all of them together: 0 new errors (only the old Squeeze one). ConfigCatalog.generated.swift hunks left out (this tree's catalog is not the regenerated one; regenerate on the PC).

1. Cyberpunk only (`rec?.id == "cyberpunk-2077"` and pool-low = 1). It can be run again safely.
2. The post-write check `file.text.contains("MADEIRA_X64_IMAGE_NOCOPY") == false` logs a false "could not rewrite" if a comment mentions the key. A line ending in tab or \r is not matched, so the file is rewritten unchanged on every library load.
3. Appending `env.MADEIRA_JIT_POOL_AUTO = 0` drops the trailing newline. Above the "added" header it would change the list hash. Unlikely (v2 already sets it).
4. An existing auto-tune record still lists NOCOPY, so "Fix this game" shows a stale line.
Catalog: env.MADEIRA_STRIP_LAUNCHER_NOCOPY.
