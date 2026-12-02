#!/usr/bin/env python3
"""check-pending-prs-in-steps.py: fail when a pending-prs fix marked ready/queued/reviewed is in no build step and no ledger line.

Usage:
  check-pending-prs-in-steps.py [--pending DIR] [--ledger FILE] [--steps steps.tsv ...] [--list]
Defaults: --pending /mnt/project-files/pending-prs, --ledger plans/pending-ledger.tsv (next to pending-prs, i.e.
/mnt/project-files/plans/pending-ledger.tsv), --steps build-0.2.18*/steps.tsv found under the current directory.
Exit 0 = PASS, 1 = some marked fix is unaccounted for (names printed), 2 = bad ledger line or bad arguments.

"Marked" (in this order):
 1. A line `BUILD-STATUS: <value>` in the folder's README.md (the convention from 2026-12-02). Values:
      ready | queued | reviewed            -> marked: must be a step or in the ledger
      in-<n>                               -> accounted for (already in build/step n); no ledger line needed
      not-this-build: <reason>             -> accounted for, the reason is mandatory (empty reason = error)
      withdrawn | parked: <reason>         -> not marked
 2. Old folders (no BUILD-STATUS line): the FIRST line in README.md that starts with STATUS (also "**Status", "Status:",
    "## Status"). Marked when that line has QUEUED, READY, "second review PASS/OK/done", "reviewed: PASS" or
    "PASS WITH NOTES" (case-insensitive), unless it also says WITHDRAWN, PARKED, DROPPED, SUPERSEDED, "NOT for",
    "do not ship", "not ready", "awaiting", "needs second review", "not (second-)reviewed" or FAIL.
    Without a README STATUS line: the first of REVIEW.md's first 20 lines with an upper-case verdict word marks the
    folder when the verdict is PASS or PASS WITH NOTES (FAIL does not).
A marked fix is accounted for when:
 - its folder name is a step's slug in any --steps file (patch "NN-<slug>.patch" or the fix column's first word), or
 - the ledger has `<fix>\\tin\\t<step-or-build>` or `<fix>\\tnot-this-build\\t<reason>` (reason mandatory).
Ledger: tab-separated, '#' comments and blank lines allowed.
"""
import argparse, glob, os, re, sys

KEYS = re.compile(r'\bqueued\b|\bready\b|second review:? *(pass|ok|done)|pass with notes|\breviewed:? *pass', re.I)
NEG = re.compile(r'withdrawn|parked|dropped|superseded|not for |do not ship|not ready|not yet ready|awaiting'
                 r'|needs? (a )?second review|not (yet )?(second[- ])?reviewed|\bfail', re.I)
VERDICT = re.compile(r'\b(PASS WITH NOTES|PASS|FAIL)\b')   # REVIEW.md: an upper-case verdict word
BS = re.compile(r'^\s*BUILD-STATUS:\s*(.*?)\s*$', re.I | re.M)
ST = re.compile(r'^\W*status\b.*$', re.I | re.M)


def read(p, n=None):
    try:
        with open(p, errors='replace') as f:
            return f.read() if n is None else ''.join(f.readline() for _ in range(n))
    except OSError:
        return ''


def marking(folder):
    """-> (state, text): state in marked / in / not-this-build / bad / none."""
    readme = read(os.path.join(folder, 'README.md'))
    m = BS.search(readme)
    if m:
        v = m.group(1)
        lv = v.lower()
        if lv in ('ready', 'queued', 'reviewed'):
            return 'marked', 'BUILD-STATUS: ' + v
        if re.match(r'in-\S+$', lv):
            return 'in', v
        if lv.startswith('not-this-build'):
            reason = v.split(':', 1)[1].strip() if ':' in v else ''
            return ('not-this-build', reason) if reason else ('bad', 'BUILD-STATUS not-this-build without a reason')
        if lv.startswith(('withdrawn', 'parked')):
            return 'none', v
        return 'bad', 'unknown BUILD-STATUS value: ' + v
    line = ''
    m = ST.search(readme)
    if m:
        line = m.group(0)
    else:
        head = read(os.path.join(folder, 'REVIEW.md'), 20)
        v = next((l for l in head.splitlines() if VERDICT.search(l)), '')
        if v and VERDICT.search(v).group(1) != 'FAIL' and not NEG.search(v):
            return 'marked', ('REVIEW.md: ' + v.strip())[:160]
        return 'none', v.strip()[:160]
    if line and KEYS.search(line) and not NEG.search(line):
        return 'marked', line.strip()[:160]
    return 'none', line.strip()[:160]


def step_slugs(paths):
    slugs = {}
    for p in paths:
        for row in read(p).splitlines():
            if not row.strip() or row.startswith('#'):
                continue
            cols = row.split('\t')
            if len(cols) < 3:
                continue
            n, patch, fix = cols[0], cols[1], cols[2]
            m = re.match(r'\d+-(.+)\.patch$', patch)
            if m:
                slugs.setdefault(m.group(1), f'{os.path.basename(os.path.dirname(p))} step {n}')
            first = re.split(r'[\s:(]', fix.strip(), 1)[0]
            if first:
                slugs.setdefault(first, f'{os.path.basename(os.path.dirname(p))} step {n}')
    return slugs


def ledger(path):
    entries, errors = {}, []
    for i, row in enumerate(read(path).splitlines(), 1):
        if not row.strip() or row.lstrip().startswith('#'):
            continue
        cols = [c.strip() for c in row.split('\t')]
        if len(cols) < 3 or cols[1] not in ('in', 'not-this-build') or not cols[2]:
            errors.append(f'{path}:{i}: need "fix<TAB>in<TAB>step-or-build" or "fix<TAB>not-this-build<TAB>reason": {row!r}')
            continue
        entries[cols[0]] = (cols[1], cols[2])
    return entries, errors


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--pending', default='/mnt/project-files/pending-prs')
    ap.add_argument('--ledger', default=None)
    ap.add_argument('--steps', nargs='*', default=None)
    ap.add_argument('--list', action='store_true', help='print every folder with its state')
    a = ap.parse_args()
    if not os.path.isdir(a.pending):
        print(f'no pending-prs folder: {a.pending}', file=sys.stderr)
        return 2
    led_path = a.ledger or os.path.join(os.path.dirname(os.path.abspath(a.pending)), 'plans', 'pending-ledger.tsv')
    steps = a.steps if a.steps is not None else sorted(glob.glob('**/build-0.2.18*/steps.tsv', recursive=True))
    if not steps:
        print('no steps.tsv given or found (use --steps)', file=sys.stderr)
        return 2
    slugs = step_slugs(steps)
    led, errors = ledger(led_path)
    missing, counts = [], {}
    for name in sorted(os.listdir(a.pending)):
        folder = os.path.join(a.pending, name)
        if not os.path.isdir(folder):
            continue
        state, text = marking(folder)
        if state == 'bad':
            errors.append(f'{name}: {text}')
            continue
        where = None
        if state == 'marked':
            if name in slugs:
                where = 'step: ' + slugs[name]
            elif name in led:
                where = f'ledger: {led[name][0]} {led[name][1]}'
            else:
                missing.append((name, text))
        elif state in ('in', 'not-this-build'):
            where = f'BUILD-STATUS: {state} {text}'
        counts[state] = counts.get(state, 0) + 1
        if a.list:
            print(f'{state:15} {name:45} {where or ("MISSING" if state == "marked" else "")}  | {text}')
    for e in errors:
        print('ERROR', e)
    for name, text in missing:
        print(f'MISSING {name}: marked ({text}) but in no step ({", ".join(steps)}) and not in {led_path}')
    print(f'pending-prs check: {sum(counts.values())} folders, ' + ', '.join(f'{k} {v}' for k, v in sorted(counts.items()))
          + f'; {len(missing)} missing, {len(errors)} errors -> ' + ('PASS' if not missing and not errors else 'FAIL'))
    return 2 if errors and not missing else (1 if missing or errors else 0)


if __name__ == '__main__':
    sys.exit(main())
