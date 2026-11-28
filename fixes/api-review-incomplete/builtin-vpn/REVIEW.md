# builtin-vpn: second review

Reviewed Nov 19 2026 by a second reviewer, not the author. I read the code and did not compile it. The patch was applied to a scratch copy of `source/test18` (test/test18 1d2efbe3, Nov 14). It applies cleanly there, with line offsets of -5 to -20. I had no 0.2.32 tree, so line numbers below are from test18. `src/*` matches the new files in the patch byte for byte, and `check-packet-reflect.py` passes. INDEX.md has no entries for LocalDevVPN, loopback, 10.7.0.1, JIT setup, StikJIT, lockdownd or signing refresh. Its only hit is line 102, which rules out "VPN/loopback" as the cause of Steam code 42.

## Verdict: FIX FIRST

The off switch is sound and the Swift looks right. One required change is outside the patch: the IPA packaging never gives the new extension its entitlement. Without that fix the first device test would most likely fail, and the failure would not tell us anything. Required changes R1 to R4 are below.

## 1. Off switch: today's behaviour is kept (OK)

Old code:
```
guard let self, !probe.reachable, JITNetworkShortcut.shared.enabled else { proceed(false); return }
```
New code:
```
guard let self, !probe.reachable else { proceed(false); return }
if BuiltinVPN.enabled { ... return }
self.connectViaShortcut(proceed: proceed, stopped: stopped)
...
private func connectViaShortcut(...) {
    guard JITNetworkShortcut.shared.enabled else { proceed(false); return }
```
- I compared the moved block against the original with whitespace ignored. It is identical, line for line:
  - `status = "Running the \(JITNetworkShortcut.name) shortcut…"`, still not wrapped in `L()`, as before.
  - the `stopped("Your … shortcut stopped: \(why) Check its steps in Shortcuts, then try again.")` text.
  - `self?.status = L("Waiting for LocalDevVPN…")`.
  - `waitUntilReachable(within: 15)` and the `[jit-loopback] after the shortcut` log line.
  - `self?.loopbackAnswered = probe.reachable`, then `proceed(true)`.
- `proceed` gets the same values as before:
  - `false` when the loopback answered;
  - `false` when the shortcut is off (the check moved into `connectViaShortcut`);
  - `true` after the shortcut ran.
- Self capture is the same. The guard now happens one call earlier: `connectViaShortcut` runs on a strong `self`, exactly where the old closure body ran after `guard let self`. The inner closures still use `[weak self]`.
- `BuiltinVPN.enabled` (`MadeiraConfig.flag("MADEIRA_BUILTIN_VPN", fallback: false)`) is read only after the probe has failed. It reads madeira.cfg and then getenv. When the flag is missing or 0, nothing NE-related runs. The only runtime change with the flag off is one cached config lookup.
- With the flag on, both outcomes are right:
  - If the tunnel answers, the code calls `proceed(false)`. That is correct: the shortcut did not run, so nothing needs restoring on failure.
  - If it does not answer, the code falls back to `connectViaShortcut`.
- Nit: `guard self != nil else { return }` in the tunnel branch never calls `proceed`. The old code called `proceed(false)` in that case, but that call reached `self?.enableResolved`, which does nothing once `self` is gone. JITCoordinator is `.shared`, so this never happens in practice.
- The switch is runtime only. The extension and the new app entitlements ship unconditionally. See section 5.

## 2. Swift / NetworkExtension

**The save, load and start sequence is correct:**

loadAll → find by `providerBundleIdentifier` or create a new manager → set `protocolConfiguration`, `localizedDescription`, `isEnabled = true` → `saveToPreferences` → `loadFromPreferences` (the known workaround for the first save) → `connection.startVPNTunnel()` → poll.

`startVPNTunnel()` on an `NETunnelProviderManager` connection is fine. A small point: the code re-saves the configuration on every start. That is harmless here, because the probe has already failed, so Madeira's own tunnel is not carrying traffic. It does make Madeira the selected VPN in Settings each time.

**`waitUntilConnected`:**
```
case .invalid, .disconnected where Date() > deadline.addingTimeInterval(-9.0):
```
- In Swift, a `where` clause binds to the pattern just before it. Here that is `.disconnected` only. So `.invalid` fails at once, and `.disconnected` fails only after the first second; before that it falls through to `default` and is polled again. That matches the comment and is acceptable, because `.invalid` means there is no configuration. Writing it as two separate `case` lines would make this visible to readers.
- The `-9.0` silently assumes `timeout == 10`. With any other `timeout`, the one-second grace period becomes something else. Compute it from a start time instead. This is a recommendation, not required.
- `.connecting`, `.reasserting` and `.disconnecting` go to `default` and are polled every 0.25 s until the deadline. That is correct.

**Actor and Task hops:**
- Every NE callback hops with `Task { @MainActor in … }`. The completion is typed `@MainActor`, and `waitUntilConnected` is `@MainActor`.
- `DispatchQueue.main.asyncAfter { MainActor.assumeIsolated {…} }` follows the same pattern as LoopbackProbe. It needs iOS 17, and the app's target is 17.
- At most, Swift 5 mode will warn that non-Sendable `managers`, `connection` and `completion` are captured. It should not error.
- In JITSetup, the nested `waitUntilReachable` completions are `@MainActor`, as in JITNetwork.swift:143, so calling the `@MainActor` method `connectViaShortcut` from them is fine.

**`pump()` / readPackets:**
- Re-arming `readPackets` from its own handler is the standard loop. It is asynchronous, so the stack does not grow.
- It stops when `isRunning` is false. `protocols[i]` lines up with `packets[i]`.
- `writePackets` is only called when `out` is not empty. That is correct.

**`lastStatus` is not thread safe.** It is written in `publish()` from the `setTunnelNetworkSettings` completion and from `stopTunnel`, and read in `handleAppMessage`. These can run on different queues, which makes it a data race on a Swift String. The `NSLock` is already there, so put `lastStatus` behind it. This is a recommendation; the app never sends an app message today.

**Info.plist** is correct for a packet tunnel:
- `NSExtensionPointIdentifier = com.apple.networkextension.packet-tunnel`
- `NSExtensionPrincipalClass = $(PRODUCT_MODULE_NAME).MadeiraTunnelProvider`
- `CFBundlePackageType = XPC!`

No `NSExtensionAttributes` are needed.

**Entitlements.** The values are correct, with one exception:
- The extension has `com.apple.developer.networking.networkextension = [packet-tunnel-provider]`. That is correct.
- The app has the same key. That is correct and required for `NETunnelProviderManager`.
- The app's `com.apple.developer.networking.vpn.api = [allow-vpn]` is the Personal VPN (NEVPNManager / IKEv2) capability. Packet-tunnel management does not need it. It is one more entitlement a signer can reject (**R3**).
- The extension's `get-task-allow` follows MemoryHost.entitlements. That is fine.

**Other notes:**
- `BuiltinVPN.sharedStatus` and the provider read `ProcessInfo.processInfo.environment["MADEIRA_VPN_APP_GROUP"]`. madeira.cfg `env.*` values are read through `MadeiraConfig`, not exported into the app's process environment. The extension also never gets the app's environment. So the "env MADEIRA_VPN_APP_GROUP overrides" in the README does not work from madeira.cfg in either process.
- The hard-coded `group.dfbc88d056a46f1b.1` is an identifier specific to Cameron's profile, and it would land in public source.

## 3. project.pbxproj

**References: OK.**
- All 18 new ids are defined once and referenced as expected. Examples: `C2000005` appears 4 times (definition, build file, Products, productReference) and `C5000001` appears 4 times (definition, proxy, dependency, `targets`).
- None of them collide with ids in test18. Braces and parentheses balance.
- Every object has the right `isa`: PBXBuildFile, PBXFileReference (`explicitFileType = "wrapper.app-extension"`, `BUILT_PRODUCTS_DIR`), PBXGroup, PBXContainerItemProxy (`containerPortal = A6000001`, `proxyType = 1`), PBXTargetDependency, PBXNativeTarget (`com.apple.product-type.app-extension`), PBXSourcesBuildPhase, XCConfigurationList and XCBuildConfiguration.

**Embedding: OK.**
- `C1000003` is in `36C67A194E1AE021D3C5121B /* Embed Foundation Extensions */` with `dstSubfolderSpec = 13` (PlugIns), next to MemoryHost.
- There is a dependency from the app target, and `BuiltinVPN.swift` is in the app's Sources.
- Info.plist and the entitlements file are in the group only, not in any build phase. That is correct.

**Build settings are sane:**
- `SKIP_INSTALL = YES`, as for MemoryHost.
- `APPLICATION_EXTENSION_API_ONLY = YES`.
- `PRODUCT_BUNDLE_IDENTIFIER = "$(MADEIRA_BUNDLE_IDENTIFIER).Tunnel"`, where `MADEIRA_BUNDLE_IDENTIFIER` is set at project level (line 1413), so it resolves.
- `SDKROOT` is inherited from the project (`iphoneos`).
- `LD_RUNPATH_SEARCH_PATHS` is the usual one for extensions.

**Minor points Xcode would accept:**
- There is no Frameworks phase. Auto-linking NetworkExtension through `import` works.
- There is no `TargetAttributes` entry for the new target. That is not required.
- `IPHONEOS_DEPLOYMENT_TARGET = 18.0` while the app is on 17.0. Nothing needs 18, so 17.0 would be cleaner. In practice it makes no difference, because `package-ipa.sh` overrides the target to 18.0 for every target.

## 4. Loopback by swapping src and dst

**The design is correct for TCP to lockdownd:**
1. The client connects to 10.7.0.1:62078. The /32 route sends it out the utun, with source 10.7.1.1.
2. The reflected SYN arrives on the utun as 10.7.0.1 → 10.7.1.1:62078. lockdownd accepts it, which is the same thing it does through LocalDevVPN.
3. The SYN-ACK (10.7.1.1:62078 → 10.7.0.1) is again addressed to 10.7.0.1, so it is reflected back to the client socket with the right 4-tuple.
4. Both checksums stay valid, because swapping two 16-bit-aligned terms leaves the one's-complement sum unchanged. The script proves this.
5. The packets are not martian. The destination is the utun's own local address, and the source is reachable through that same utun (included route), so the reverse-path check passes.
6. JITNetwork.swift notes that LocalDevVPN's own interface is 10.7.1.1 on the 18 Pro, so the address mirrors what already works.

**What can go wrong:**
- **`tunnelRemoteAddress: "10.7.0.1"`.** This is the address the tunnel is meant to serve. I recall, without verifying, that LocalDevVPN/StosVPN pass the device-side address here, not the reflected one. If NE ever routes the "server" address outside the tunnel, the probe reports "routed via en0, not a VPN", and we fall back to the shortcut while learning nothing. Avoid the doubt: use a different address, such as the device address or 127.0.0.1 (**R2**).
- A /16 interface mask with only a /32 route: if iOS installed a connected route for 10.7.0.0/16, a LAN in 10.7.x.x would be black-holed while the tunnel is up. LocalDevVPN carries the same risk. This is only a note.
- MTU 1400: the MSS follows the interface, and reflected packets keep their size, so this is fine.
- IPv6: there are no `ipv6Settings`, and 10.7.0.1 is IPv4 only, so this is fine. There are no DNS settings, so DNS is not touched.
- Only one VPN can be active. Starting Madeira's tunnel silently disconnects any other VPN the user has up. The probe comment's 172.19.0.1 case is exactly the situation where the probe fails and the tunnel is started.
- The tunnel is never stopped, so later `vpnInterfaceUp` checks see it as "LocalDevVPN" (utun with a 10.7. address):
  - `JITNetworkShortcut.start` then records `localDevVPNWasUp = true`, and restore will not turn LocalDevVPN back off after a fallback.
  - The SigningRefresh gates (lines 659, 842 and 853) will treat Madeira's tunnel as LocalDevVPN. That probably works, because any port to 10.7.0.1 is reflected, but it is untested.

## 5. Risk to the public build if this were merged by mistake

- **The entitlements are unconditional.** The public IPA's app signature would request NE packet-tunnel and Personal VPN. Some signers or accounts cannot grant these, for example a certificate profile without NE. If such a signer copies the binary's entitlements, installd refuses the whole app ("invalid entitlements"), not just the tunnel. The off switch does not help here.
- **There is one more appex.** Free-account signers need one more App ID per install (the limit is 10 per 7 days).
- **The hard-coded profile group id** would ship in public source.

**R4: do not merge this into main or nightly as it stands.** Keep it on a test branch. Before any merge, gate the extension and the entitlements at build time: for example, a separate entitlements file plus a package step that is used only when a build flag is set.

## Required changes (FIX FIRST)

**R1 — packaging (not in the patch).**

`tools/build/package-ipa.sh` builds with `CODE_SIGNING_ALLOWED=NO`. That means `CODE_SIGN_ENTITLEMENTS = MadeiraTunnel/MadeiraTunnel.entitlements` is never applied. The script then signs only `"$APP"`, with `Madeira.entitlements` and without `--deep`, so the appex carries no networkextension entitlement. A signer that keeps each binary's entitlements, which is what package-ipa.sh's comment says SideStore does, would sign the provider without the entitlement. NE then refuses to launch it.

Fix:
- Before the app is signed, add:
  ```
  codesign --force --sign - --entitlements "$ROOT/app/MadeiraTunnel/MadeiraTunnel.entitlements" "$APP/PlugIns/MadeiraTunnel.appex"
  ```
- Add a check next to the allow-jit one.
- Add the matching steps to the test-build checklist.

**R2.** Set `tunnelRemoteAddress` to something other than 10.7.0.1.

**R3.** Drop `com.apple.developer.networking.vpn.api` from Madeira.entitlements.

**R4.** Keep this on a test-only build, as in section 5.

## Recommended, not blocking

- Put `lastStatus` behind the lock.
- Split `case .invalid` from `case .disconnected where …`, and derive the grace period from `timeout`.
- Set the deployment target to 17.0.
- Call `BuiltinVPN.stop()` before falling back to the shortcut, or say clearly that LocalDevVPN will displace the tunnel.
- Read the app group from `MadeiraConfig`, or drop the env override from the README.
- Already listed in the README: gen-config-catalog.py and the translation of "Starting Madeira's own tunnel…".

The device test then tells us:
- Settings › VPN shows "Madeira";
- the log shows `[builtin-vpn] connected` and `[builtin-vpn] loopback reachable (connected via utunN 10.7.1.1)`;
- JIT completes without the shortcut.

## Fixes applied (Nov 19)
R1 to R3 done, R4 followed (separate test build only), lastStatus lock and start-time check done. See README "Review fixes". Not re-reviewed.

## Second review (Claude API, Nov 28 2026)
Independent pass by claude-opus-5-5 (adaptive thinking) from the patch, README/REVIEW and excerpts of the 0.2.180 source. It had no compiler and no device, so 'unproven' means not shown by the text it saw. Its source excerpts were incomplete for Wine/FEX/build files, so 'applies' claims are replaced by the real `patch --dry-run` result below.
Apply check (patch --dry-run on merged 0.2.180 tree): builtin-vpn.patch: FAIL:  Hunk #1 FAILED at 258. | 1 out of 1 hunk FAILED
Verdict: INCOMPLETE (model ran out of output tokens; partial text below, unverified).
```json
{
  "verdict": "FIX_FIRST",
  "applies_to_0_2_180": "unproven",
  "off_switch": "present",
  "blockers": [
    {
      "what": "The off switch is runtime only. The new app entitlement and the appex ship even with the switch off. The author says a signer without the capability can make iOS refuse the whole app, which would hit every game, including BO3 and OW2. This patch must not go into the merged 0.2.180 nightly.",
      "evidence": "README: \"R4: SEPARATE TEST BUILD ONLY ... the new entitlement ships even with the switch off, and a signer without the capability can make iOS refuse the whole app.\" Patch: \"+\t<key>com.apple.developer.networking.networkextension</key>\" in app/Madeira/Madeira.entitlements",
      "fix": "Keep it out of the merged nightly. Mark it as a separate test-build branch in next-build-checklist. Alternatively, gate the entitlement, the embed phase and the target dependency behind a build-time option (for example a package-ipa.sh flag) so that the default IPA has none of them."
    },
    {
      "what": "The patch base is 0.2.32 and the last apply test was on test18, not 0.2.180. It was never compiled and was not re-reviewed after the R1–R4 fixes. The 0.2.180 excerpt lookup returned NOT FOUND even for files that already exist (JITSetup.swift, project.pbxproj, package-ipa.sh), so no context line can be checked.",
      "evidence": "README: \"Patch is against Madeira Nightly 0.2.32 source ... WRITTEN, NOT COMPILED\" and \"Not re-reviewed after the fixes. Not compiled.\" Excerpts: \"mod/app/Madeira/JITSetup.swift: NOT FOUND in 0.2.180 source\"",
      "fix": "On the laptop, apply the patch to a clean 0.2.180 tree, especially the JITSetup hunk @@ -258 and the pbxproj hunks, then build it in Xcode. Also check whether the target needs a TargetAttributes entry."
    },
    {
      "what": "The extension's deployment target is higher than the app's. With the switch on, iOS 17 devices would get an appex that cannot run.",
      "evidence": "Patch: \"IPHONEOS_DEPLOYMENT_TARGET = 18.0;\" vs REVIEW.md: \"It needs iOS 17, and the app's target is 17.\"",
      "fix": "Set the MadeiraTunnel target's IPHONEOS_DEPLOYMENT_TARGET to the app's value (17.0)."
    },
    {
      "what": "The config catalog entry for the new switch is missing. The host test the README cites is not in the patch.",
      "evidence": "README: \"Build step: gen-config-catalog.py (new switch), translations for \\\"Starting Madeira's own tunnel…\\\".\" and \"check-pac
