# fex-ios-apply review

## Self-review
- **Read:**
  - build/fex-ios/build.sh (full)
  - tools/build/build-fex-ios.sh (full)
  - build/fex-patches/apply.sh (full)
  - build/fex-arm64ec/build.sh:1-30
  - tools/build-ipa.sh:20-45
  - .github/workflows/build.yml:120-170
  - tests/host/check-ci-component-keys.py (full)
  - the relevant parts of check-clean-bootstrap.py and check-build-inputs.py
  - pending-prs/fex-apply-check (patch and README)
- **Applies cleanly:** yes. `patch -p1 --dry-run` on pristine copies of the 4 files gives no offset or fuzz. It also applies cleanly on top of all 12 batch-1 patches, applied in the README order.
- **Host checks:**
  - `bash -n` passes on both changed shell scripts.
  - `python3 -I tests/host/check-ci-component-keys.py` on a copy of the tree gives "PASS: 4119 …" before the patch and "PASS: 4120 …" after it. The new fex-patches case invalidates exactly {fex, ipa}.
  - Not run: tests/host/check-build-inputs.py, which needs xcodebuild/xcrun and fails in this Linux container before reaching any FEX assertion. Also not run: apply.sh itself against a FEX git checkout (unchanged by this patch).
- **Not checked:** a real CI run, or whether the 27 patches apply on the FEX pin from a fresh clone. build/fex-patches/README.md:18 says they must, and the laptop's ARM64EC build relies on it.

## Laptop compile: pending

## Second review: pending
