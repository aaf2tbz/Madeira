# find-on-steam-keep-name: Find on Steam no longer overwrites a name the player typed
Base: source/madeira-0.2.180 (patch paths a/app/Madeira/...; `git apply --check` passes from source/madeira-0.2.180/Madeira). From the Nov 28 app review (plans/app-review-2026-11-28, artifact XGpbnAkMpWVYWnX4oEfz7K).
File: find-on-steam-keep-name.patch. Combined with the other 7: app-review-bugs-all/app-review-bugs-all.patch (same changes, Library.swift and Localizable.xcstrings conflicts already merged).
**Status: written, NOT swiftc-checked (no Swift in cloud), NOT built, NOT device-tested. Second review: see REVIEW.md.**

## What it does
Find on Steam (Library details) set the title to Steam's name every time. Now it takes Steam's name only while the title is still the one Madeira made from the program file name (same rule as Library.swift:1730/1743: file name without extension, _ to space, case-insensitive) or is empty. It still links the Steam ID and resets the cover so Steam art is used.
## OFF SWITCH
`env.MADEIRA_FIND_STEAM_KEEP_NAME = 0`: always take Steam's name, as before. Default on. Add to ConfigCatalog.generated (category "App & front end").
## Files touched / limits
Library.swift only. RunStatusStore.keys uses the title for non-Steam games, so a kept custom title keeps its old rating key (that was already the case before Find on Steam).
## Online: Steam's own non-Steam shortcuts and SteamTinkerLaunch keep the shortcut name separate from artwork lookups (https://www.github.com/sonic2kk/steamtinkerlaunch/wiki/Custom-Game-Artwork, https://www.gamingonlinux.com/2025/08/valve-makes-steam-library-customisation-a-little-easier-in-the-latest-steam-beta).
