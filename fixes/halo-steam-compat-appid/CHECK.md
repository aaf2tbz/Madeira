# CHECK: halo-steam-compat-appid
- NOT in any build. Data-only Swift list, written on the laptop at Cameron's request (Nov 28). Patch -p1 at the root of the 0.2.180 tree (GameRecommendations.swift + check-game-recommendations.py).
- Gives Halo: The Master Chief Collection (App ID 976730) its own recommended list: the standard line plus `env.STEAM_COMPAT_APP_ID = 976730`.
- Only useful together with fix/pp-valve-wine-picks 0001 (msi HACK, which reads STEAM_COMPAT_APP_ID; Madeira never set it, so that patch was inert).
- Host test passes here (Swift fixture included). Same two files as the other game-list patches: counts must be merged in the apply-all.
- Second review needed (the author is the laptop). Test on device: install MCC with both changes; look for msi's "HACK: setting winver 502." line.
- Off: delete the line from Halo's config (or this list).
