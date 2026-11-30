# beamng-force-dx11: BeamNG.drive's own config passes -gfx dx11 (for build 183)

Thread "Fix BeamNG.drive crash on iPhone", Nov 29-30 2026. Base: source/madeira-0.2.181. One Swift file (GameRecommendations.swift, recommendation version 2 -> 3). Not compiled, not device-tested.

## Evidence (iPhone, 0.2.182, logs BeamNG.drive.x64.exe-2026-11-29_19-26-39 and _19-27-37)
- 19:26 run: launcher started the game as `... -gfx vk --single-process ...`; game log `Failed to create Vulkan device from Apple A19 Pro GPU: ErrorFeatureNotPresent`, `features2 fillModeNonSolid`, `vkDevice.cpp(1840) : Fatal-ISV - Unable to find a usable Vulkan GPU`; then `wine: Unhandled page fault on read access to 612F6D6F632E64B5 ... (thread 018c)` and `[child-end] beamng.drive.x64.exe status=0xc0000005 lived=7.66s`. Thread 018c = "FMOD mixer thread"; the bad pointer is bytes "ed.com/a" of the string store.steampowered.com/app/284160/BeamNGdrive (read as a pointer). The fault comes after the abort: secondary, cause of the stale read unproven.
- 19:27 run: launcher started it with `-gfx dx11`; window title "Direct3D11"; game log reached "show main menu", "ui finished loading", "Transition completed"; exit 0 when Cameron quit. Why the launcher switched (his click or its own fallback) is unproven.
- Recommendation comment (iPad, Nov 3): DirectX 11 in the launcher's emulated-x86 mode worked; Vulkan has no driver.
- Docs: BeamNG documents `-gfx vk`, `-gfx dx11`, `-gfx d3d12` (Arguments and Settings page, BeamNG.tech; D3D11 value marked Windows). Default on Windows from 0.39 is D3D12; the launcher picks the renderer.

## Change
`env.MADEIRA_CHILD_ARGS` gets `-gfx dx11` before `--single-process`; version 3.

## Off switch
Delete `-gfx dx11` from BeamNG's own config line (or the game's Reset to Recommended after the version bump restores v3). No global switch.

## Unproven / limits
- The launcher already puts `-gfx <x>` in the command line; ours is appended after it. Which duplicate wins is unproven. If the first wins, the real fix is to choose the DirectX 11 / emulated launch in BeamNG's launcher by hand.
- Vulkan itself can't work until KosmicKrisp reports fillModeNonSolid. Mesa's KosmicKrisp docs do not mention it either way (checked docs.mesa3d.org kosmickrisp + workarounds pages). Source/vulkaninfo not checked.
