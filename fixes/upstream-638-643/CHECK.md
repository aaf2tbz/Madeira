Six log-only ports of TimmyTurner51's upstream willfaust/Madeira PRs 638-643 (01 = his git format-patch, use git am to keep authorship; 02-off-switch.patch = ours).
Apply order per folder: 01 then 02. 640 needs 01b-rebased-on-181.patch instead of 01. 640 and 642 stack. 641 and 643 are Wine patch files: apply into the wine tree by hand (nothing in the build applies patches/ for them).
Off switches: MADEIRA_POOL_IMG_TOP=0 (639), MADEIRA_HTTP_LOG=0 (641 and 643).
Source base is 0.2.181 (the owner thread checked against the release zip; the laptop only has 0.2.180: say so if a hunk misses). FPS overlay: keep our fps-overlay-vulkan-presents, skip his #636.
Laptop: apply, compile what you can, second review, RESULT.md.
