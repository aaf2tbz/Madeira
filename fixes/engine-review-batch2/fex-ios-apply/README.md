# fex-ios-apply (engine review E282, marker ml-erE282)

## What
The iOS FEXCore libraries that the app links are now built from a FEX tree that has Madeira's FEX patches (build/fex-patches/*.patch) applied, the same way the ARM64EC and WOW64 FEX modules already are.

Four small changes:
- `tools/build/build-fex-ios.sh`: call `build/fex-patches/apply.sh` before cmake. It goes after the CI cache early-exit, so a cache hit still skips the build. **This is the script the real build runs.**
- `build/fex-ios/build.sh`: the same call, so the hand-run script matches (this is the one the finding names).
- `.github/workflows/build.yml`: the FEX iOS cache key now also hashes `build/fex-patches/**`, the same way the i386 key hashes `build/dxmt-patches/**` (build.yml:181). Without this, CI would keep reusing an iOS FEXCore cached before a patch was added or changed.
- `tests/host/check-ci-component-keys.py`: one new case saying that a change under build/fex-patches must invalidate the `fex` and `ipa` caches.

## Why (what the build does today)
I checked this before changing anything, as the brief asks.
- **The real iOS FEXCore build is `tools/build/build-fex-ios.sh`, not `build/fex-ios/build.sh`.**
  - tools/build-ipa.sh:32 `"$ROOT/tools/build/build-fex-ios.sh"`.
  - CI, .github/workflows/build.yml:153-154: `git submodule update --init --recursive --depth 1 FEX` then `tools/build/build-fex-ios.sh`.
  - Neither script calls apply.sh. A grep over the repo outside FEX/wine/dxmt finds `apply.sh` called only at build/fex-arm64ec/build.sh:16 and build/fex-wow64/build.sh:12.
- **How the patches get in today.** Only through the working tree.
  - The 0.2.180 snapshot's FEX tree already holds them. `patch -R --dry-run` succeeds for 0010 and 0027.
  - So a laptop build that has already run fex-arm64ec/build.sh (or that has the patches sitting uncommitted in FEX) links a patched FEXCore.
  - The CI `fex` job starts from a fresh `--depth 1` submodule (build.yml:153). It never runs apply.sh. Its cache key covers only the FEX pin and the two build scripts (build.yml:141, before the patch).
  - So a CI-built IPA's iOS FEXCore has none of the 27 patches. That includes the FEXCore-side ones: 0010 intel-flags, 0012 pop-rsp-fault, 0013 x87-flags, 0016/0023 crashmailer, 0017 kuser-rebase, 0018/0021 cpu-identity, 0019 code-buffer-big, 0020 multiblock-fault-rip. Each of these has a `+++ b/FEXCore/...` header, which I checked by grepping the patch headers.
- The app links FEXCore: app/Madeira/FEXBridge.mm:1-2 "Bridge between iOS app and FEXCore", and includes FEXCore headers at :13-20. **I did not check which FEXCore code paths the app actually runs.**
- apply.sh is safe to call again: a patch that is already applied is reported, not re-applied (apply.sh:34-41, and the same after fex-apply-check).

## Games
None directly. This only matters for a build where the app-side FEXCore and the PE-side FEX differ (a CI build, or a clean checkout). Inferred, unproven: I have no log from a CI-built IPA showing a difference.

## Off switch
None (build scripts only; brief rule 3). Revert the patch to go back.

## Online
Not applicable (local build scripts). The GitHub Actions `hashFiles` glob form is the one already used at build.yml:181.

## Credit
None.

## Test
- **Laptop.** `tools/build-ipa.sh` (or `tools/build/build-fex-ios.sh`) should print `fex-patches: 00NN-… already applied` for all 27 patches before the cmake output. It should not print `does not apply` or exit 1.
- **CI.** The `Build FEX for iOS` step should print `fex-patches: applied 0001-…` … `0027-…` (it starts from a fresh submodule). The fex cache key will change once.
- **iPad.** Nothing new appears in game logs.

## Needs rebuild of
The iOS FEXCore static libraries (FEX/build-ios) and then the app.

## Clash with other pending-prs
- None of the pending-prs patches touch these four files (grep of `+++` headers).
- fex-apply-check (batch 1) changes only build/fex-patches/apply.sh. This patch calls that script and works with either version: it applies after fex-apply-check with no offsets.
- With fex-apply-check applied, a stale or misnumbered patch now also stops the iOS FEXCore build. That is intended.
