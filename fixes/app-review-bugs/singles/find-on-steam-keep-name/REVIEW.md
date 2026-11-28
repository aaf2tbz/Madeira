# Review: find-on-steam-keep-name (second reviewer, by reading; no Swift compiler)

## Verdict
OK with nits (one behaviour regression to decide on, finding 1).

## Files touched
Library.swift only: new `private var renamesFromSteam: Bool` in LibraryDetail (before `iniGameFolder`), and the `.sheet(isPresented: $findCover)` at old line 3899.

## Compile risks
None found.
- `entry.relativePath` (String, Library.swift:276), `entry.title`, `URL(fileURLWithPath:).deletingPathExtension().lastPathComponent`, `replacingOccurrences`, `caseInsensitiveCompare(...) == .orderedSame` are all valid Foundation.
- `SteamSearchView(query:select:)` memberwise init with trailing closure `{ match in ... }` is the same shape as before (struct at Library.swift:3975, `select: (SteamMatch) -> Void`); a multi-statement closure with an explicit `Void` contextual type is fine; the `.sheet` content closure is still one expression, so ViewBuilder is happy. `renamesFromSteam` is read inside an escaping closure of a struct View: implicit self is allowed for structs.

## Behaviour check
Does what README says: Steam ID is always linked and the cover reset (`entry.steamID = match.id; entry.coverFile = nil` unchanged); the title is replaced only if it is empty or equals the program file name (extension off, `_` to space, case-insensitive), the same rule `inspect` uses to make the title (Library.swift:1730, 1743). Flag off: `renamesFromSteam` returns true, so title is always replaced: old behaviour exactly.
- The check runs when a match is tapped (inside the closure), against the current title, which is correct even if the player edited the title field while the sheet was open.

## Other games/screens affected
Only the Find on Steam sheet in Library details (`libraryPage`, Library.swift:3624-3629), shown for every non-Desktop entry. Effect on entries that already have a store title (Steam, GOG, Epic, itch, EA installs, imported or renamed ones): their title does not equal the file name, so Find on Steam no longer renames them. For a Steam-installed game that is harmless. Cover logic (Library.swift:2476, 3633) is untouched. RunStatusStore keys use title for non-Steam games (README notes this); not changed by the patch, but a kept title now keeps its key where before it changed to Steam's name.

## Invariants
- steamID is linked and coverFile reset on every pick, regardless of the flag or the title rule.
- With the flag off, `entry.title = match.name` always runs.
- Titles Madeira generates must keep the same derivation as `inspect` (if `inspect` ever changes how it builds titles, this rule must change with it).

## Golden checks to do on device
1. Add a hand-made game "Some_Game.exe": Find on Steam, pick "Some Game: Deluxe": title becomes Steam's name, cover becomes Steam art.
2. Rename the title to "My Fallout" first, Find on Steam, pick Fallout: title stays "My Fallout", steamID linked, cover is Steam art.
3. Empty title field: Find on Steam fills it.
4. Pick a wrong match first, then search again and pick the right one (finding 1): see what happens.
5. Flag off in madeira.cfg + relaunch: title is always replaced.

## Findings
1. (behaviour regression, decide) A wrong first pick cannot be corrected by Find on Steam any more. After the first pick the title equals Steam's name (not the file name), so the second search (which is pre-filled with `entry.title`, Library.swift:3899) links the new Steam ID but leaves the title as the first, wrong, name. Before the patch the second pick fixed both. Options: also take Steam's name when the title equals the previous Steam match's name (e.g. remember the last match name in a @State and compare), or accept and document it (the player can edit the title field).
2. (nit) `made` is not trimmed while `title` is; a file name with leading/trailing spaces would never match. Practically impossible.
3. (nit) A game renamed by the player to something that equals the file name is treated as "not typed by the player" and is renamed. Unavoidable with this rule, and harmless.
4. README says add the flag to ConfigCatalog.generated: not in the patch; confirm it is added.

## Author follow-up (Nov 28)
- Accepted, documented: after a wrong first pick the title is Steam's name, so a second Find on Steam keeps it. The player can type the right name in Title (the field sits right above the button), or set env.MADEIRA_FIND_STEAM_KEEP_NAME = 0.
