#!/usr/bin/env bash
# apply-delta-0.2.182.sh <0.2.181 Madeira source root>
#
# Applies the build-182 steps (build-0.2.182/steps.tsv) in order to the 0.2.181 source the PC built 181 from
# (= clean 0.2.180 + apply-all-0.2.181.sh). Same rules as apply-all-0.2.181.sh: --fuzz=0; a step that already
# reverse-applies is SKIPPED and logged; anything else that does not apply exactly stops the script, nothing after
# it is touched. Then sets the version to 0.2.182 / build 182 in the Xcode project. Log: <root>/apply-delta-0.2.182.log.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
B="$HERE/build-0.2.182"
ROOT="$(cd "${1:?usage: apply-delta-0.2.182.sh <0.2.181 source root>}" && pwd)"
LOG="$ROOT/apply-delta-0.2.182.log"
[ -f "$ROOT/app/Madeira/Library.swift" ] && [ -d "$ROOT/wine" ] || { echo "not a Madeira source root: $ROOT" >&2; exit 2; }
[ -f "$ROOT/build/fex-patches/0028-madeira-0.2.181-fixes.patch" ] || { echo "no build/fex-patches/0028-madeira-0.2.181-fixes.patch: not a 0.2.181 tree?" >&2; exit 2; }
[ ! -e "$ROOT/.apply-delta-0.2.182-done" ] || { echo "already applied to $ROOT" >&2; exit 2; }
: > "$LOG"
say() { printf '%s\n' "$*" | tee -a "$LOG"; }
skipped=0
say "== $(grep -vc '^#' "$B/steps.tsv") steps in order"
while IFS=$'\t' read -r n file fix off; do
  [[ "$n" == \#* || -z "$n" ]] && continue
  pf="$B/patches/$file"
  if (cd "$ROOT" && patch -R --dry-run -s --fuzz=0 -f -p1 < "$pf") > /dev/null 2>&1; then
    say "SKIP $n $fix: already in this tree (reverse-applies)"; skipped=$((skipped+1)); continue
  fi
  if ! out=$(cd "$ROOT" && patch --dry-run --fuzz=0 -f -p1 < "$pf" 2>&1); then
    say "STOP at $n $fix ($file): it does not apply exactly (fuzz 0) here:"; say "$out"; exit 1
  fi
  (cd "$ROOT" && patch -s --no-backup-if-mismatch --fuzz=0 -f -p1 < "$pf") >> "$LOG" 2>&1
  off_=$(grep -oE 'offset -?[0-9]+' <<<"$out" | sort -u | tr '\n' ' ' || true)
  say "ok $n $fix ${off_:+($off_)}  [off: $off]"
done < "$B/steps.tsv"
# wine-linux ships tools/obelisk/*.sh; patch does not always keep the executable bit.
chmod +x "$ROOT"/tools/obelisk/*.sh 2>/dev/null || true
# Version 0.2.182 / build 182 (so KravaSigner sees a new build). Every target's setting, whatever it was.
pbx="$ROOT/app/Madeira.xcodeproj/project.pbxproj"
sed -i.bak -E 's/MARKETING_VERSION = [0-9.]+;/MARKETING_VERSION = 0.2.182;/; s/CURRENT_PROJECT_VERSION = [0-9]+;/CURRENT_PROJECT_VERSION = 182;/' "$pbx" && rm -f "$pbx.bak"
say "version: $(grep -c 'MARKETING_VERSION = 0.2.182;' "$pbx") x MARKETING_VERSION = 0.2.182, $(grep -c 'CURRENT_PROJECT_VERSION = 182;' "$pbx") x CURRENT_PROJECT_VERSION = 182"
[ "$skipped" = 0 ] || say "NOTE: $skipped step(s) were already in the tree and were skipped (see SKIP lines)."
touch "$ROOT/.apply-delta-0.2.182-done"
say "== done. Next (BUILD-BRIEF-182.md): regenerate ConfigCatalog, native rebuilds, segment-size check, package."
