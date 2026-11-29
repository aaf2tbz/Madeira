# unity-vdcfg — env.MADEIRA_VDCFG_PATH = 1 by default for Unity players (BD2 white screen)

Patch: unity-vdcfg-1.patch (patch -p1 from the Madeira source root; Library.swift and WineProcessBridge.m). dry-run OK on 0.2.180 alone and after delphi-x87-1.patch (hunks 1-2 apply with fuzz 1-2 and an offset: re-run patch --dry-run if either file moves). NOT compiled (no Swift/Xcode here): laptop typecheck needed.

Problem: Brown Dust II (Unity) showed a white screen with music. Proof (iPad, Nov 28): Player.log `RenderTexture.Create failed: width & height must be larger than 0` x115,460; Madeira log `[vdcfg-mismatch] QueryDisplayConfig ... answered success with 0 paths 0 modes ... 1 monitor(s) without a source skipped`, and the window went from client 1152x800 to 1x1 (window 9x35). With env.MADEIRA_VDCFG_PATH = 1 in the card's config the real title and sign-in screen appeared at 60 fps (coordinator report, vdcfg\bd2-signin-1600.jpg). Same fix already known for REPLACED (INDEX.md).

Fix: for a program with UnityPlayer.dll in its own folder, applyEnvironment exports MADEIRA_VDCFG_PATH=1 (and unsets it otherwise, so it never leaks to the next game). MADEIRA_VDCFG_PATH added to the bridge's per_launch list and to the session-end unset list.
Off switch: env.MADEIRA_UNITY_VDCFG = 0 in madeira.cfg. Also skipped when madeira.cfg has its own env.MADEIRA_VDCFG_PATH line; a game's own config line always wins (applied later).
Risk: any other Unity game now lists the virtual monitor's path in QueryDisplayConfig. That is the same code that runs for REPLACED and BD2 today when the key is set; no other Unity game was tested. Golden-game check suggested (one Unity game that works now).
Needs: laptop typecheck + independent second review.
