# engine-review-batch5 (agpl-rpmalloc-source, apply after batches 1-4)
E281: AGPL section in FEX/LICENSE-MADEIRA.md (inside the FEX submodule: ship that hunk as fex-patch 0028 if a root patch cannot land there) plus AGPL-3.0 text in LICENSES/ and app/Madeira/licenses/.
E368: pinned rpmalloc f7f3e0b kept on camhoc/Madeira branch fix/rpmalloc-madeira-0.2.180 (DO NOT DELETE it; the build fetches from it via git url.insteadOf). Off: MADEIRA_RPMALLOC_MIRROR = 0.
Laptop: apply, bash -n the scripts, check build.yml parses, confirm git ls-remote of the willfaust URL with the helper sourced returns the camhoc branch. Write RESULT.md.
