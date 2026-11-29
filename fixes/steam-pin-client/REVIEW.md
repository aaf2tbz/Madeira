# REVIEW: steam-pin-client
- Only adds two flags to one generated line, only when the client file hash equals the pinned build, so unpinned clients behave exactly as before.
- Reads steamclient64.dll fully (~tens of MB, mapped) once per desktop Steam start; hash is not cached.
- Second review: PENDING. Compile check: PENDING (CryptoKit guard matches existing file; MadeiraConfig.flag(_:fallback:) is used the same way in Library.swift).
- Risk: -skipinitialbootstrap on a folder whose files are incomplete. Mitigated: pin applies only when steamclient64.dll equals the pinned hash, but the rest of the client is not checked (unproven).
- Second review (subagent, 2026-11-28): compile/escaping look fine. Found: -skipinitialbootstrap with a Dock-only folder (no bin/cef web helper) may break the desktop start. FIXED: only -nobootstrapperupdate is added. UNPROVEN that this flag alone stops the client moving to a newer build (it covers the bootstrapper's self-update); needs a device test. Still not compiled.

## Second review (Claude API, Nov 28 2026)
Independent pass by claude-opus-5-5 (adaptive thinking) from the patch, README/REVIEW and excerpts of the 0.2.180 source. It had no compiler and no device, so 'unproven' means not shown by the text it saw. Its source excerpts were incomplete for Wine/FEX/build files, so 'applies' claims are replaced by the real `patch --dry-run` result below.
Apply check (patch --dry-run on merged 0.2.180 tree): steam-pin-client.patch: p1 OK
Verdict: FIX_FIRST; off switch: present.
- process item: Force-unwrap on the Steam launch path. If no candidate matches winDir, every desktop Steam start crashes the app. The excerpts do not show how `candidates` and `winDir` are built, so it is unproven that a match always exists.
- process item: The new config key has no config catalog entry. The queue treats a missing catalog entry as a gap (see tf-syscall-l1: "needs ConfigCatalog entry"). The patch only touches two Swift files.
- process item: Cannot verify that the patch applies or compiles. Both target files are missing from the 0.2.180 excerpts, yet the patch edits them as existing files (hunks at @@ -4220 and @@ -143). Several symbols it relies on are not shown in any excerpt: `clientSHA256`, `import CryptoKit` in SteamRuntime.swift, 
- note: The author's REVIEW.md is stale and contradicts the patch. It says "Only adds two flags" and lists "Risk: -skipinitialbootstrap", but the patch adds only `let pinFlags = pinClient ? " -nobootstrapperupdate" : ""`. Update REVIEW.md so the second reviewer is not misled.
- note: The root cause is unproven, as the README itself says ("Candidate cause (UNPROVEN)"). Whether -nobootstrapperupdate alone stops the client moving to a newer build is also unproven (REVIEW: "UNPROVEN that this flag alone stops the client moving"). The Big Picture precedent ("Library.swift ~795") is not in the excerpts. A device test is required before this counts as a fix for code 30.
- note: Performance: `Data(contentsOf:options: .mappedIfSafe)` plus SHA256 over tens of MB runs on every desktop Steam start, with no cache. It is likely on the main actor (ContentView, unproven). Consider caching by file size plus mtime, or hashing off the main thread.
- note: The default is ON, but it only changes behaviour when the hash equals the pinned build (`== clientSHA256`). Otherwise the bat line is byte-identical to before.
- note: Effect on golden games is unproven: whether Black Ops 3 or Overwatch 2 go through this prepareSteamLaunch bat is not shown. Device tests needed: the README's Fallout NV and Undertale Dock starts, plus BO3 via Steam if it uses this path.
- note: `#if canImport(CryptoKit) ... #else return false` is safe: when CryptoKit is unavailable the pin is silently off.
- conflict: No queued patch in the checklist conflict table touches ContentView.swift or SteamRuntime.swift (file-level only; the laptop apply-all test must confirm).
- conflict: Possible overlap in purpose: the Steam Input port pieces (steam-sdl3-x64 and later 'SDL init in Dock' pieces) and the dock-* patches (dock-offline-vpn-recheck, dock-eac-entry) also touch Steam/Dock startup. Whether any of them edit the same steam-launch.bat line is unproven; grep for 'steam-launch.b
- conflict: MADEIRA_STEAM_PIN_CLIENT must be checked for duplicate definition in the apply-all duplicate-key pass.
