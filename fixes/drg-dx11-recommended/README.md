# drg-dx11-recommended: Madeira's recommended settings for Deep Rock Galactic (for build 183)

Thread "Find what broke Rain World and DRG", Nov 29 2026. Base: source/madeira-0.2.181 (GameRecommendations.swift only). Swift only. NOT compiled (no Swift here), NOT device-tested as a list.

## Evidence
- Black-screen FINDINGS (Nov 28 06:30Z): iPad 0.2.180, Madeira Dock + launch option -dx11 + env.MADEIRA_EC_HOOK_TRACE = 0, pool-split = 1, env.MADEIRA_X64_IMAGE_NOCOPY = 1: title, then in game at 60 FPS, input moved the view. Log line `FSD-Win64-Shipping.exe" FSD -nohmd -dx11`.
- Without -dx11 on 0.2.101 (exe direct): D3D12 via madeira-d3d12, 60 fps, black, command buffers "0 ENDED IN ERROR". -dx12 on KosmicKrisp: VK_ERROR_INVALID_SHADER_NV (kk-dx12 log).
- 0.2.181 has no Deep Rock Galactic list (grep GameRecommendations.swift for 548430: none).

## Change
New list `deepRockGalactic` (id deep-rock-galactic, version 1) with those three lines and programArguments "-dx11", registered by SteamTitle app 548430.

## Unproven / risks
- The working run used Steam's own launch option; whether the Launch arguments field (programArguments) is what Dock passes on is unproven. Check on the iPad: log must show `FSD -nohmd -dx11`.
- The recommended lines only apply to a config Madeira wrote or that is untouched; an old config keeps its lines.
- DRG's NOCOPY is NOT touched by pending-prs/cyberpunk-strip-nocopy (it only acts when rec id == "cyberpunk-2077" and the config has pool-low = 1; DRG's config has no pool-low).
- Off switch: none beyond deleting the lines or Reset to Recommended; REVIEW needed on whether a madeira.cfg switch is wanted.
