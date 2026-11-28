# Second review checklist: agpl-rpmalloc-source
- CI: `GIT_CONFIG_*` set in the workflow-level env must not clash with any step that sets its own GIT_CONFIG_COUNT. A grep of build.yml finds none. `actions/checkout@v4` runs git as a child process, so it inherits the env. Please confirm on the first CI run that "Fetching submodule FEX/External/rpmalloc" goes to camhoc/Madeira.
- `rpmalloc-mirror.sh` appends to an existing GIT_CONFIG_COUNT rather than overwriting it.
- camhoc/Madeira is public (API `private:false`), so anonymous fetches work on the laptop and in CI.
- Licence wording: read the new LICENSE-MADEIRA.md section against THIRD-PARTY-NOTICES.md "Code from MetalSharp (AGPL-3.0)" for consistency.
- The file list for the AGPL code is taken from the source comments: patch 0005 :10/:84/:148/:279 and patch 0010 :187, plus 0010's +++ lines. The Wine part (signal_arm64ec.c:2900) stays listed in THIRD-PARTY-NOTICES only.
- Risk: low. Neither change touches code; if the CI fetch breaks, the variable puts the old URL back.
