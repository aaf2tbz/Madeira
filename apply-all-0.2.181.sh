#!/usr/bin/env bash
# apply-all-0.2.181.sh <clean 0.2.180 Madeira source root>
#
# Applies every 0.2.181 fix in ship order (build-0.2.181/steps.tsv) to a CLEAN 0.2.180 tree,
# then adds the new files, the Mesa KosmicKrisp patches and the DXVK / vkd3d-proton patches
# into the tree's own patch folders (their build.sh files apply them). Stops on the first
# patch that does not apply cleanly; nothing after it is touched. Logs every step to
# <root>/apply-all-0.2.181.log. Steps already in 0.2.180 are not in steps.tsv
# (see build-0.2.181/already-in.tsv). Made by the laptop from applyall.py's final ORDER.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
B="$HERE/build-0.2.181"
ROOT="$(cd "${1:?usage: apply-all-0.2.181.sh <clean 0.2.180 source root>}" && pwd)"
LOG="$ROOT/apply-all-0.2.181.log"
[ -f "$ROOT/app/Madeira/Library.swift" ] && [ -d "$ROOT/wine" ] || { echo "not a Madeira source root: $ROOT" >&2; exit 2; }
[ ! -e "$ROOT/.apply-all-0.2.181-done" ] || { echo "already applied to $ROOT (remove .apply-all-0.2.181-done only on a fresh copy)" >&2; exit 2; }
: > "$LOG"
say() { printf '%s\n' "$*" | tee -a "$LOG"; }

skipped=0
say "== main tree: $(grep -vc '^#' "$B/steps.tsv") patch files in ship order"
while IFS=$'\t' read -r n file dir p fix; do
  [[ "$n" == \#* || -z "$n" ]] && continue
  pf="$B/patches/$file"
  if [ "$p" = "-" ]; then   # a patch with an explicit target file (its header names another path)
    args=(--fuzz=0 -f "$ROOT/$dir"); wd="$ROOT"
  else
    args=(--fuzz=0 -f "-p$p"); wd="$ROOT/$dir"
  fi
  # Strict: no fuzz. A step whose change is already in the tree (it REVERSE-applies) is skipped, never re-added:
  # a fuzzy forward apply of such a step duplicated code in sigbus-diag and token-secattr-empty (PC build, 07:40Z).
  if (cd "$wd" && patch -R --dry-run -s "${args[@]}" < "$pf") > /dev/null 2>&1; then
    say "SKIP $n $fix $file: already in this tree (reverse-applies)"; skipped=$((skipped+1)); continue
  fi
  if ! out=$(cd "$wd" && patch --dry-run "${args[@]}" < "$pf" 2>&1); then
    say "STOP at $n $fix ($file): it does not apply exactly (fuzz 0) here:"; say "$out"; exit 1
  fi
  (cd "$wd" && patch -s --no-backup-if-mismatch "${args[@]}" < "$pf") >> "$LOG" 2>&1
  off=$(grep -oE 'offset -?[0-9]+' <<<"$out" | sort -u | tr '\n' ' ' || true)
  say "ok $n $fix $file ${off:+($off)}"
done < "$B/steps.tsv"

say "== new files"
while IFS=$'\t' read -r dst fix; do
  [ -n "$dst" ] || continue
  [ ! -e "$ROOT/$dst" ] || { say "STOP: $dst already exists (not a clean 0.2.180?)"; exit 1; }
  mkdir -p "$(dirname "$ROOT/$dst")"; cp "$B/newfiles/$dst" "$ROOT/$dst"; say "new $dst ($fix)"
done < "$B/newfiles.tsv"
# The new Swift/C files must also be in the Xcode project (app target Sources; the .h only as a file reference).
if ! out=$(cd "$ROOT" && patch --dry-run --fuzz=0 -f -p1 < "$B/newfiles-pbxproj.patch" 2>&1); then
  say "STOP: newfiles-pbxproj.patch does not apply exactly to app/Madeira.xcodeproj/project.pbxproj:"; say "$out"; exit 1
fi
(cd "$ROOT" && patch -s --no-backup-if-mismatch --fuzz=0 -f -p1 < "$B/newfiles-pbxproj.patch") >> "$LOG" 2>&1
say "pbxproj: 6 sources + wcp_untar.h added to the Madeira target"

say "== FEX and Dock stack patches (the steps above already changed FEX/ and madeira-dock/ in this tree;"
say "   these let build/fex-patches/apply.sh and build/dock-patches/apply.sh redo the same on a clean checkout)"
for pair in "fex-patches:FEX:0028-madeira-0.2.181-fixes.patch" "dock-patches:madeira-dock:0008-madeira-0.2.181-fixes.patch"; do
  IFS=: read -r pd src f <<<"$pair"
  t="$ROOT/build/$pd/$f"
  [ ! -e "$t" ] || { say "STOP: build/$pd/$f already exists"; exit 1; }
  git -C "$ROOT/$src" apply -R --check "$B/fex-dock/$f" 2>>"$LOG" || { say "STOP: $f does not match $src/ after the steps"; exit 1; }
  cp "$B/fex-dock/$f" "$t"; say "$pd $f (matches $src/)"
done

say "== Mesa KosmicKrisp patches -> build/mesa-ios/patches (applied by build-kosmickrisp.sh)"
for f in "$B"/mesa/kosmickrisp-ios-*.patch; do
  t="$ROOT/build/mesa-ios/patches/$(basename "$f")"
  [ ! -e "$t" ] || { say "STOP: $(basename "$f") already exists"; exit 1; }
  cp "$f" "$t"; say "mesa $(basename "$f")"
done

say "== PC-only: DXVK and vkd3d-proton patches -> their build/<x>/patches (NOT test-applied on the laptop)"
for x in dxvk vkd3d-proton; do
  for f in "$B"/pc-only/$x/*.patch; do
    t="$ROOT/build/$x/patches/$(basename "$f")"
    [ ! -e "$t" ] || { say "STOP: build/$x/patches/$(basename "$f") already exists"; exit 1; }
    cp "$f" "$t"; say "$x $(basename "$f")"
  done
done

[ "$skipped" = 0 ] || say "NOTE: $skipped step(s) were already in the tree and were skipped (see SKIP lines)."
touch "$ROOT/.apply-all-0.2.181-done"
say "== done. Next (BUILD-BRIEF.md): regenerate ConfigCatalog, fix-markers.sh, native rebuilds, package."
