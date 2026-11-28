# exe-window-blocker-log (engine review item 4, marker ml-er4)

## What
When the app cannot widen the executable window ("[exe-window] could NOT widen ..."), it now also logs
the first mapping inside the wanted range: base, size, protection, VM user_tag, share mode, dyld image
(dladdr) and how many MB above the window's end it starts (that is how far the window could have grown).
It uses the same vm_region_64 / vm_region_recurse_64 / dladdr probe as the base-window failure (ml1097).
Log only: no allocation, no behaviour change.

## Why
- app/Madeira/StikJITHelper.swift:628 makes one FIXED vm_allocate for the whole extension at
  `exeWinBase + exeWinSize`; on failure :638-640 logs only
  `"[exe-window] could NOT widen the window to %dMB (kr=%d): something already holds [0x%lx,0x%lx)"`.
  (The surrounding widen code is the madeira-bcd exe-window-mb block; it is not changed, the new lines
  only follow its failure log.)
- The base-window failure path already names its occupant: StikJITHelper.swift:498-526
  (`ml1097: occupant of 0x140000000: region ... user_tag=%u ...`).
- Records: plans/retest-queue.md:26 (CS2, `c0000018 + "[exe-window] could NOT widen"`); engine review
  part3b-virtual-rest.md finding 1 cites INDEX.md:178 (Civ VII, `could NOT widen the window to 896MB (kr=3)`)
  and pending-prs/pool-reserve/README.md (Requiem, `could NOT widen the window to 576MB (kr=3)`).

## Games
- Civilization VII, Resident Evil Requiem: blocker suspected from their logs (main thread stack /
  a 16 KB tag-1 mapping, per part3b finding 1). This log should confirm it directly.
- CS2: blocker unknown (part3b: unproven).
- Persona 4 Golden (Sentry #4): named in the task brief; I read no P4G log, so the link is unproven.
This patch fixes none of them; it names what blocks the window.

## Off switch
None: log only (per FIX-BRIEF rule 3, only behaviour changes need one).

## Online
XNU vm_region semantics (returns the region at or above the address):
https://git.saurik.com/apple/xnu.git/blob/HEAD:/osfmk/man/vm_region.html . Nothing found on this symptom itself.

## Credit
None (own code; mirrors the in-tree ml1097 probe).

## Test (iPad/iPhone log)
On a game with exe-window-mb (or a big fixed-base exe) whose widen fails, right after the
"could NOT widen" line expect one of:
- `[exe-window] ml-er4: first blocker in [0x148000000,0x...): region 0x...+...KB prot=a/b user_tag=N share=N, M MB above the window's end (the window could grow to X MB); <image>`
- `[exe-window] ml-er4: no mapping found in [...] (vm_region kr=..., next region 0x...); the failure (kr=...) is not an occupant`
user_tag 30 = stack (VM_MEMORY_STACK); 1 = malloc (VM_MEMORY_MALLOC).

## Needs rebuild of
app

## ConfigCatalog
No new env key.
