# dock-check-strnlen

Engine review 2026-11-28, batch 4, area DXMT. Marker `ml-erE378`.
Apply from the Madeira root: `patch -p1 < dock-check-strnlen.patch`.

## What
madeira-dock/tools/check.sh builds the Dock host unit tests with `-std=c11`. Under glibc that hides strnlen, so friends_format.c failed with -Werror on Linux/WSL, and `build-runtime-component.sh dock` stopped. On Linux only, the check now adds `-D_DEFAULT_SOURCE`, which only adds declarations. macOS and the mingw PE build are unchanged.

## Why
- madeira-dock/src/friends_format.c:5 `#include <string.h>`, :28 `strnlen(in, 4096)`.
- madeira-dock/tools/check.sh:17-18 (pristine) `-std=c11 ... -Werror`.
- tools/build/build-runtime-component.sh:39 runs `build/madeira-dock/build.sh --check` (from the finding; not re-read).
- Run here, HOST_CC=gcc: pristine check.sh rc=1 ("implicit declaration of function 'strnlen'", "all warnings being treated as errors"); patched rc=0 with all five tests printing PASS.

## Games
Steam (Dock) build only. The shipped dockhost.exe is a mingw build and is not affected.

## Off switch
```
none (host-check script; no runtime change).
```

Online: nothing searched (local glibc feature-test behaviour, reproduced here).

## Credit
none.

## ConfigCatalog
no new env key.

## Test
`HOST_CC=gcc bash madeira-dock/tools/check.sh` on Linux: exit 0 and five PASS lines.

## Needs rebuild of
nothing (host check only).
