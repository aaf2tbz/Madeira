# Ready-to-paste for GameRecommendations.swift (written against the 0.2.181 source; line numbers differ in 184/185)
Evidence: iPad 0.2.183, 2 of 2 clean runs with the line, freeze without it (see README.md). Terraria Steam App ID 105600, install folder "terraria", program Terraria.exe (the folder and exe names are from the game page's Steam path ...\steamapps\common\Terraria; exe name not checked on disk).

## 1. Title row (next to the escapists2 row near line 1688; copy that row's shape)
    SteamTitle(appIDs: [105600], folders: ["terraria"],
               programs: ["terraria.exe"], steamPrograms: [], list: terraria),

## 2. The list (next to `static let escapists2`)
    /// Terraria (Steam App ID 105600). Device-tested on an iPad Air M4 (2026-11-30, 0.2.183): on 32-bit Wine Mono the world drew
    /// then froze (a guest spin loop, "[mono-site] ml1280 plain guest RWX: SMC detection disabled after the backpatcher was found").
    /// MADEIRA_WOW_RWX_PLAIN = 0 keeps stores going through the pool alias: 2 of 2 runs clean, walking, 5+ minutes.
    static let terraria = GameRecommendation(
        id: "terraria", title: "Terraria", version: 1,
        config: """
        # Madeira's recommended settings for Terraria.
        # Reset to Recommended, at the bottom of the game's settings, brings them back.
        env.MADEIRA_EC_HOOK_TRACE = 0
        env.MADEIRA_WOW_RWX_PLAIN = 0
        """,
        avx: false, nvidia: false, wineVCRT: false, display: "fit")

Note: display "fit" and the avx/nvidia/wineVCRT flags are copied from Escapists 2, not tested for Terraria; Terraria's run used 'display 1152x800 fit' per the log, so "fit" matches. Check the exe-name match in match() the way the Escapists 2 row does.

## FEZ
FEZ does NOT share this entry. It is a 32-bit Wine Mono game on the default (unset) RWX_PLAIN, but it has never been seen freezing and is not in the iPad library, so it is untested. Do not add a line for it until it is tested.
