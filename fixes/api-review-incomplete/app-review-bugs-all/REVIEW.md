# Second review: app-review-bugs-all (combined patch)
Reviewer: fresh second reviewer. Checked mechanically (no Swift compiler).

## Verdict: OK with nits (as a container); it inherits the Needs change items of shared-setup-show-all
The combined patch is a faithful merge of the 8 singles. Do not ship it until shared-setup-show-all's compile error (switchLines nested `$0`) and the 300 character cap on Battle.net's CHILD_ARGS are fixed, then re-merge. I reviewed only shared-setup-show-all and onboarding-translate for code; the other six singles were checked here for presence only.

## Files touched
13 files: BatchMove, ExternalDrives, GameSetupShare, GetHelpView, Library, LogTrail, NewLook, Onboarding, RunStatus, SigningRefresh, SteamGames, SteamOwnedLibrary (.swift) and Localizable.xcstrings. 2474 insertions, 34 deletions.

## Compile risks
Same as the singles (see shared-setup-show-all REVIEW.md item 1). The merged Library.swift region is syntactically sound: the copy-settings helper (`copiedSettings`) is followed by `renamesFromSteam`, both inside LibraryDetail, and the `.sheet` closure for SteamSearchView is the multi-line version.

## Behaviour check (merge verification)
- `git apply` of the combined patch from the directory above app/ onto a copy of source/madeira-0.2.180's app/Madeira: applies cleanly.
- I applied the 8 singles in order to another copy (Swift files only; Library.swift for find-on-steam-keep-name does not apply after copy-settings-real because both insert at the same spot, which is the merged overlap the README names). Result versus combined: every Swift file byte-identical except Library.swift. Library.swift differs by exactly the two hunks of find-on-steam-keep-name (`renamesFromSteam` and the `.sheet` closure), and both are present in the combined file, nothing extra. So combined = all 8 singles, no missing or extra change.
- Localizable.xcstrings: parses as JSON, no duplicate keys (checked with an object_pairs_hook), top-level fields unchanged, no existing key altered or removed, 1157 keys. Each single's added keys applied to the base individually: copy-settings 0, ipad-this-device-label 2, signing-expiry-warning 5, find-on-steam 0, stopped-box 1, badge-after-stop 1, shared-setup 3, onboarding 43 = 55 new keys, no key added by two singles, and the combined catalog equals base plus those 55 exactly (same values). README says 56; the true count is 55 (1157 - 1102).

## Off switch
Each single keeps its own flag; the merge did not change any flag logic.

## Other games/screens affected
Union of the singles' screens; see each single's README.

## Invariants
No file outside the 13 above changed. Merge introduced no code of its own.

## Golden checks on device
Run the golden checks of each single (shared-setup-show-all and onboarding-translate are in their REVIEW.md), plus one pass in German through onboarding and Apply Shared Setup.

## Findings
1. Blocked by shared-setup-show-all fixes (compile error, 300 char cap); regenerate this combined patch after fixing.
2. Nit: README says 56 new keys; it is 55.
3. Nit: none of the new flags are in ConfigCatalog.generated.swift.

## Author follow-up (Nov 28)
- Both blockers from shared-setup-show-all fixed and the combined patch regenerated (applies to 0.2.180). Also includes the copy-settings NVIDIA and iPad picker nits.

## Second review (Claude API, Nov 28 2026)
Independent pass by claude-opus-5-5 (adaptive thinking) from the patch, README/REVIEW and excerpts of the 0.2.180 source. It had no compiler and no device, so 'unproven' means not shown by the text it saw. Its source excerpts were incomplete for Wine/FEX/build files, so 'applies' claims are replaced by the real `patch --dry-run` result below.
Apply check (patch --dry-run on merged 0.2.180 tree): app-review-bugs-all.patch: p1 OK
Verdict: INCOMPLETE (model ran out of output tokens; partial text below, unverified).

