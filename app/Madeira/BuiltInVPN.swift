// SPDX-License-Identifier: GPL-3.0-or-later
// Madeira Converter Exception: see LICENSE-EXCEPTION.md
//
// Madeira VPN: the loopback tunnel in MadeiraVPN.appex (app/MadeiraVPN), which
// makes this device's lockdownd answer at 10.7.0.1 the way LocalDevVPN does, so
// JIT needs no second app. It works only when Madeira is signed with the Network
// Extensions entitlement (packet-tunnel-provider) on both the app and the
// extension. Free Apple IDs never have it, and SideStore removes it. Without it,
// Madeira falls back to LocalDevVPN as before. Log tag: [jit-vpn].

import Foundation
import NetworkExtension

enum BuiltInVPN {
    static let entitlement = "com.apple.developer.networking.networkextension"
    static let name = "Madeira VPN"

    /// The extension's bundle identifier as installed. A signer that renames
    /// Madeira renames its extensions too, so it is read, never assumed.
    static var extensionBundleID: String? {
        guard let url = Bundle.main.builtInPlugInsURL?.appendingPathComponent("MadeiraVPN.appex") else { return nil }
        return Bundle(url: url)?.bundleIdentifier
    }

    /// This install's signature lets Madeira run its own packet tunnel.
    static var entitled: Bool { appEntitlementStrings(entitlement).contains("packet-tunnel-provider") }

    static var isAvailable: Bool { unavailableReason == nil }

    /// Why Madeira VPN cannot run in this install; nil when it can.
    static var unavailableReason: String? {
        if extensionBundleID == nil { return "This build of Madeira has no VPN extension." }
        if !entitled {
            return "Madeira's signature has no Network Extensions (packet tunnel) entitlement. Sign it with a profile that includes it, or use LocalDevVPN."
        }
        return nil
    }

    /// Adds Madeira VPN to Settings › VPN (iOS asks once to allow it) and connects
    /// it. `completion` runs on the main thread with nil once the tunnel is
    /// starting; LoopbackProbe.waitUntilReachable then tells when it routes.
    static func connect(completion: @escaping @MainActor (Error?) -> Void) {
        Task { @MainActor in
            do {
                try await start()
                completion(nil)
            } catch {
                LogStore.shared.log("[jit-vpn] connect failed: \(error.localizedDescription)", level: .error)
                completion(error)
            }
        }
    }

    @MainActor private static func start() async throws {
        guard let id = extensionBundleID else {
            throw NSError(domain: "MadeiraVPN", code: 1,
                          userInfo: [NSLocalizedDescriptionKey: unavailableReason ?? "Madeira VPN is unavailable."])
        }
        let managers = try await NETunnelProviderManager.loadAllFromPreferences()
        let manager = managers.first {
            ($0.protocolConfiguration as? NETunnelProviderProtocol)?.providerBundleIdentifier == id
        } ?? NETunnelProviderManager()
        let isNew = manager.protocolConfiguration == nil
        if isNew || !manager.isEnabled {
            let proto = NETunnelProviderProtocol()
            proto.providerBundleIdentifier = id
            proto.serverAddress = "10.7.0.1"
            manager.protocolConfiguration = proto
            manager.localizedDescription = name
            manager.isEnabled = true
            LogStore.shared.log("[jit-vpn] saving the VPN configuration (new=\(isNew ? 1 : 0))")
            try await manager.saveToPreferences()
            // A configuration just saved must be loaded again before it can start.
            try await manager.loadFromPreferences()
        }
        switch manager.connection.status {
        case .connected, .connecting, .reasserting:
            LogStore.shared.log("[jit-vpn] already connected")
        default:
            try manager.connection.startVPNTunnel()
            LogStore.shared.log("[jit-vpn] starting")
        }
    }

    /// Disconnects Madeira VPN if it is connected. Nothing else is changed.
    static func disconnect() {
        Task { @MainActor in
            guard let id = extensionBundleID,
                  let managers = try? await NETunnelProviderManager.loadAllFromPreferences() else { return }
            for manager in managers
            where (manager.protocolConfiguration as? NETunnelProviderProtocol)?.providerBundleIdentifier == id {
                manager.connection.stopVPNTunnel()
                LogStore.shared.log("[jit-vpn] disconnected")
            }
        }
    }
}
