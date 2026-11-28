# builtin-vpn (TEST BUILD ONLY)

Written Nov 19 2026 at Cameron's request. Patch is against Madeira Nightly 0.2.32 source (app/ incl. Madeira.xcodeproj). WRITTEN, NOT COMPILED (no Xcode here), NOT DEVICE-TESTED. Own design; no BCD code. Not for the public build: it adds VPN entitlements that a signer without them may reject.

## What it does
Madeira gets its own packet tunnel, an app extension (`MadeiraTunnel.appex`, bundle id `<app id>.Tunnel`), to replace LocalDevVPN for JIT setup. When JIT setup finds 10.7.0.1 not answering and the switch is on, Madeira starts its tunnel, waits up to 6 s for the loopback, and only if that fails goes on to the Madeira JIT shortcut and LocalDevVPN exactly as today.

The tunnel claims only 10.7.0.1 (one host route; all other traffic keeps its normal route). Every IPv4 packet sent there is handed back to the device with source and destination swapped, so lockdownd (62078) and the JIT port answer as they do through LocalDevVPN. Swapping two addresses leaves the IP and TCP/UDP checksums valid (they are sums), so nothing is recomputed; check-packet-reflect.py proves it on a real-shaped TCP packet. Device address 10.7.1.1/16, which LoopbackProbe already accepts as "LocalDevVPN's interface".

## Switch
`env.MADEIRA_BUILTIN_VPN = 1` turns it on. **Off by default** (missing or 0 = never started, nothing changes; the extension just sits in the app). Logs `[builtin-vpn]`. First start: iOS asks once to "Add VPN Configurations".
A Settings toggle is not added yet: first prove the tunnel on a device, then a toggle (3 mockups first).

## Signing (Cameron's KravaSigner profile, screenshots Nov 19)
Development profile, team Z9LJXP32VS, application-identifier Z9LJXP32VS.app.lake6191.velvet1751, networkextension includes packet-tunnel-provider, networking.vpn.api allow-vpn, app groups group.dfbc88d056a46f1b.1-5.
- The app's Madeira.entitlements gains `networkextension = [packet-tunnel-provider]` (no `vpn.api`: a packet tunnel does not need it); the extension's MadeiraTunnel.entitlements has `networkextension = [packet-tunnel-provider]`.
- The extension is embedded exactly like MadeiraMemoryHost (same "Embed Foundation Extensions" phase, PlugIns folder) and its id follows the same rule as .JITHelper and .MemoryHost (`$(MADEIRA_BUNDLE_IDENTIFIER).Tunnel`). The signer re-signs it the same way it re-signs those two today. UNVERIFIED: whether KravaSigner keeps the extension's networkextension entitlement (it does keep the app's other capabilities). The first device test answers it: Settings › VPN shows "Madeira" and the log says `[builtin-vpn] connected`.
- App groups: the extension writes its last status to `madeira-tunnel-status.txt` in group.dfbc88d056a46f1b.1 (env MADEIRA_VPN_APP_GROUP overrides); the app shows it in the log. Without the group, nothing breaks (the status file is simply absent). The group is not added to the entitlements files; if the signer does not add it, the file is skipped.

## Files
New: app/MadeiraTunnel/{MadeiraTunnelProvider.swift, PacketReflect.swift, Info.plist, MadeiraTunnel.entitlements}, app/Madeira/BuiltinVPN.swift. Changed: app/Madeira/JITSetup.swift (ensureLoopback: the shortcut path moved unchanged into connectViaShortcut, tunnel tried first when on), app/Madeira/Madeira.entitlements, Madeira.xcodeproj/project.pbxproj (new target C5000001 MadeiraTunnel modeled on MadeiraJITHelper, embed, dependency, BuiltinVPN.swift in the app's sources; checked: braces/parens balance, no duplicate or undefined ids).

## Not done / risks
- Not compiled: Xcode may want the target in TargetAttributes; the extension links NetworkExtension through `import` (auto-link).
- Unproven that iOS accepts a packet written back with the device's own tunnel address as destination (LocalDevVPN works this way in effect, but I did not read its code).
- SigningRefresh also uses the loopback; it is not wired to the tunnel yet (only JIT setup).
- The tunnel stays up after JIT setup until iOS or the user turns it off (BuiltinVPN.stop exists, not called).
- Build step: gen-config-catalog.py (new switch), translations for "Starting Madeira's own tunnel…".

## Review fixes (Nov 19, after REVIEW.md FIX FIRST)
- R1: `tools/build/package-ipa.sh` now ad-hoc signs `PlugIns/MadeiraTunnel.appex` with `MadeiraTunnel.entitlements` before the app, and stops the build if the appex lacks packet-tunnel-provider. Before this the appex shipped with no entitlement and iOS would never start it.
- R2: `tunnelRemoteAddress` is now 127.0.0.1, so 10.7.0.1 itself is never routed outside the tunnel.
- R3: `vpn.api` removed from Madeira.entitlements.
- R4: SEPARATE TEST BUILD ONLY (Cameron's call too). Do not put this in the single merged nightly: the new entitlement ships even with the switch off, and a signer without the capability can make iOS refuse the whole app.
- Also: `lastStatus` read/write now under the lock; the "refused" test uses the real start time instead of assuming a 10 s timeout.
- Known, left as is: starting the tunnel disconnects any other VPN the player has on; the tunnel stays up after JIT, so the shortcut's restore treats it like LocalDevVPN.
- Not re-reviewed after the fixes. Not compiled. Patch still applies together with app-intents-launch in either order.
