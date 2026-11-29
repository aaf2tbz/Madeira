# REVIEW cyberpunk-strip-nocopy
Status: author's own check only. NEEDS second review + laptop compile before a build.
- Check: GameProfile(windowsPath:).text get/set and GameProfile.parse exist in 181 (GameProfiles.swift:38,56) - yes.
- Check: MadeiraConfig.flag("MADEIRA_STRIP_LAUNCHER_NOCOPY") defaults true when unset (same call as MADEIRA_JIT_POOL_AUTO).
- Check: ConfigCatalog line is hand-added to a generated file; regenerate or keep both in step.
- Check: prepare() is called per entry at library load (Library.swift:1340/1742), so the strip runs before a launch. Confirm no launch path reads the config before that.
- Apply check: diff made against 181 files; run `patch --dry-run -p1` in the build tree.
Off switch: present (env.MADEIRA_STRIP_LAUNCHER_NOCOPY = 0).
