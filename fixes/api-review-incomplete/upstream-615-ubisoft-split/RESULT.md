# RESULT: upstream-615-ubisoft-split

Checked on the Linux laptop against 0.2.180-og.

Same 19 patches as fix/ubisoft-farcry (fixes/upstream-615-ubisoft-split), which I checked on the PC's 0.2.180 with its apply.sh: Compile: FAIL as a series. See fix/ubisoft-farcry RESULT.md: wine/0002 duplicates 0.2.180's bnet-woa-recheck; apply.sh silently loses 0006's kill-reap hunk and 0007's ios_ubi_cef_patch call (a later .rej overwrites the earlier one before hand-merge.py reads it); 0008's Dock launcher-skip core hunks reject. Typecheck OK; check-kill-reap / check-ubi-cef fail for those lost hunks.
Review: FAIL until those three are fixed.
