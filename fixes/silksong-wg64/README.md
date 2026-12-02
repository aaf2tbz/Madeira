# silksong-wg64: recommended list for Hollow Knight: Silksong (Steam 1030300)

Thread "Fix Silksong black screen after New Game". Written Dec 1 2026. STATUS: QUEUED for 184 (data only), second review NOT done.

Symptom (0.2.183 iPad, silksong-183.log in sweep-183-batch1 zip): New Game then black at 60 FPS, 3+ min. Game config held only `env.MADEIRA_EC_HOOK_TRACE=0`. Line 35217: `WindowsVideoMedia error 0xc00d36bb while reading archive:/CAB-.../...resource`; line 35128 mfmp4srcsnk.dll not loadable.
Test (iPad, 0.2.183, settings only, 1 run): WG_64BIT=1, WG_VIDEO_FORMAT=argb32, D3D11_NO_VIDEO_DEVICE=1 -> opening scene drawn at 60 FPS ~60 s after New Game; 0 lines of 0xc00d36bb/0xc00d5212/[vproc]. Zip: silksong-cult-videolines-183-2026-11-30.zip. Not played past the opening scene.

Change: one GameRecommendation + one SteamTitle row (appID 1030300, folder "hollow knight silksong", program "hollow knight silksong.exe"), copied in shape from planetCrafter. Patch applies to the 0.2.181 tree (patch --dry-run OK).
Off switch: `env.MADEIRA_WG_64BIT = 0` in the game's config (or delete the four lines). Only a game matched as Silksong is affected.
NOT done / for the build thread: tests/host/check-game-recommendations.py edits (id set, SteamTitle count +1, no-defaults tuple, Swift fixture counts) are not in this patch (test file not in the 181 source tree); same shape as planet-crafter-wg64. Program/folder name casing unverified. Cult of the Lamb same lines loaded at 46 FPS (intro video unknown); not in this patch.
Same-fix retest: Planet Crafter, AVICII Invector, Cult of the Lamb.
