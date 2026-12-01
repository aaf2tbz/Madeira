# RESULT: game-only-probes (laptop, Dec 1)
- **Apply:** the Swift parts apply on the 184 tree with offsets only (port184.diff here). The diff's hand edit of ConfigCatalog.generated.swift is dropped. The same change is made in gen-config-catalog.py (gen.diff: the five probe rows now say default 0 + scope, plus a new row env.MADEIRA_GAME_ONLY_PROBES). Regenerate on the PC.
- **Compile: NOT DONE YET.** The typecheck was stopped (the laptop ran low on memory); waiting for Cameron's OK to run it again.
- **Review:** REVIEW-2 (fresh reviewer) already says OK. Not added to 184 until it compiles.
