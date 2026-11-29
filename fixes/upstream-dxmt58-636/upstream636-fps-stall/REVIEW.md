# upstream636-fps-stall (app, FPSOverlay.swift only)

Credit: TimmyTurner51, willfaust/Madeira PR #636 commit f4a6256 ("keep the FPS HUD honest" part only). Madeira GPL-3.0 code (rule 5 OK).
What: when the game's present counter stops moving for 2 s, the FPS pill shows "STALL Ns" in red instead of the last FPS, the 10 s [promote] line adds "game presents +N", and a one-time [stall] line is logged after 10 s.
Off switch: env.MADEIRA_FPS_STALL = 0 (ours; read once at launch).
Taken from #636: ONLY FPSOverlay.swift. Not taken: his .wcp import (we have our own, fix/wcp-import / WCPStore), his OrientationLock (we already have GameOrientation "landscape on start", app-wide + per game: one approach per problem), the rest of the 66 files.
ORDER: ship only together with or after fps-overlay-vulkan-presents (ours). Without our Vulkan counter, every KosmicKrisp game (Elden Ring) would read STALL forever, because its counter never moves.
Applies: git apply --check clean on the real 0.2.181 source (checked Nov 29); different file from fps-overlay-vulkan-presents (WiniosGL.m), so no text clash.
NOT compiled (Swift typecheck on the laptop; check MadeiraConfig.flag is callable from a file-level let). Review: none yet.
Test: retest row in plans/retest-queue.md: a DXMT game, pause it via the Home button for a few seconds or hit a loading freeze, the pill shows STALL, then recovers to FPS.
