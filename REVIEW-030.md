# REVIEW: 0.3.0 private test (Wine Linux engine on 0.2.183), Dec 1

An independent reviewer read the merged commit (read-only, nobody who wrote it). The laptop then fixed the must-fix items and re-checked.

## Findings and what was done
| # | finding | severity | done |
|---|---|---|---|
| 1 | Input added in 0.2.182, after the fork's base, still went straight to Wine iOS (`winios_post_key` / `winios_pointer` / `winios_post_touch_*`). In a Wine Linux game it was lost: on-screen control buttons (ContentView `TouchControlButton.send`), mouse/trackpad wheel (HardwareInput, 182 scroll path), stick-threshold actions (GestureZones `holdThreshold`), shortcut macros `key` / `tap` (SavesAndShortcuts). | must-fix | **Fixed**: all four go through `SessionInput.key/.pointer/.touchDown/.touchUp`. In a non-bundled build SessionInput calls the same winios_* function, so nothing changes there. Re-typechecked; check-hardware-input PASS. |
| 2 | voile-lkd listed as GPL-3.0: if LKD contained Linux kernel code it would be GPL-2.0-only. | must-fix (check) | **Checked upstream**: Zagrios/voile-lkd is GPL-3.0. LKD reimplements about 375 Linux syscalls on Darwin, not kernel code. Its NOTICE lists HyperLinux (Apache-2.0), FEX (MIT) and the uapi headers (GPL-2.0 WITH Linux-syscall-note, numeric ABI facts only). The notice row now says so. |
| 3 | The Converter Exception does not cover the engine or Zagrios's code. | should-fix | **Fixed**: stated in THIRD-PARTY-NOTICES. |
| 4 | Missing rows: DXMTNative.framework, Neptune's Mesa/virglrenderer, Linux Wine in the downloaded Voile archive. | should-fix | **Fixed**: rows added. |
| 5 | New engine files had no SPDX line. | note | **Fixed**: `GPL-3.0-or-later` + a twentyrru credit line on the Swift, C++, ObjC and script files. |
| 6 | "GPL-3.0" may mean GPL-3.0-only, so a bundled build would be GPL-3.0-only. | note | Stated in the notices. |
| 7 | A Linux session still reserves 183's exe window at 0x140000000 under 64 GiB, so on a fragmented phone the 768 MB arena can come out smaller, with no message. | note | Left as is (183 behaviour, not harmful). |
| 8 | The DonorPool "ml1150 donor pool" log line also prints for the Linux tier; `purgeable` is ignored there. | note | Left as is. |
| 9 | A `bundled` guard in ContentView repeats the check inside runsOnWineLinux. | note | Harmless, left as is. |

## A build without the frameworks behaves like 183
Every new branch depends on `runsOnWineLinux`, which is false without `bundledInThisBuild`; on `isGameSession` / `requiresRestart`, which only start() sets; or on `ObeliskLinuxSession.bundled`. What still runs:
- SessionInput: an NSLock, then the same winios_* call.
- GamepadInput: `linuxOutput == nil`, so it calls winios_gamepad_set_state as before.
- DonorPool: the same add function, and the pressure source still starts.
- StikJIT: `contiguousOnly` is false, so the expression is unchanged.
- FPS: the extra frame term is 0.
- BackgroundRun: `linuxGameRunning` is false.
- The launch screen is unchanged.
- bundle-core.sh with both settings unset: removes old copies and exits 0.

## GPL / AGPL parts (all GPL; no AGPL found)
| part | licence | where |
|---|---|---|
| Wine Linux engine: ObeliskLinux*.swift, LinuxRuntimeInstaller.swift, LinuxSwap.swift, LinuxLaunchProgress.swift, SessionInput.swift, integration/ObeliskCore/, tools/obelisk/, runtime/, plus its edits to the 0.2.180 files (@twentyrru) | GPL-3.0-or-later (Madeira derivative; the fork repo is GPL-3.0) | source, in this step |
| Obelisk iOS engine core (Zagrios) | GPL-3.0 | ObeliskCore.framework (prebuilt, 0.2.180-eac release) |
| voile-lkd: LKD, fexdarwin, wsd (Zagrios) | GPL-3.0 | inside ObeliskCore.framework |
| Neptune (Zagrios) | GPL-3.0 | inside ObeliskCore.framework and the guest files |
| Voile runtime (Zagrios) | GPL-3.0 | NOT distributed; the app downloads it |
| Linux Wine (inside Voile) | LGPL-2.1-or-later | NOT distributed |

Distributing a bundled IPA means offering the corresponding source of the three prebuilt downloads. That source is the upstream repos at the commits their build used; the fork's `obelisk/` folder holds "every source line of the iOS work". The PC should keep the fork's commit (7226622) with the private IPA.

## Verdict
PASS WITH NOTES for a **private** test build, after the fixes above. Not device-tested.
