// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright 2026 ft7t8drgwf-wq
// Madeira Converter Exception: see LICENSE-EXCEPTION.md

import Foundation
import NetworkExtension

/// (builtin-vpn) The app's side of Madeira's own tunnel (MadeiraTunnel extension). Off unless
/// env.MADEIRA_BUILTIN_VPN = 1. JIT setup asks for it only when the loopback does not answer, and goes on to
/// the Madeira JIT shortcut and LocalDevVPN, exactly as before, when the tunnel is off, fails or does not make
/// 10.7.0.1 answer. First start: iOS asks once to allow the VPN configuration. Our own design.
enum BuiltinVPN {
    static var enabled: Bool { MadeiraConfig.flag("MADEIRA_BUILTIN_VPN", fallback: false) }

    /// The extension's bundle id: the app's own plus ".Tunnel" (the target's PRODUCT_BUNDLE_IDENTIFIER).
    static var providerBundleID: String { (Bundle.main.bundleIdentifier ?? "com.willfaust.madeora") + ".Tunnel" }

    /// The word the extension last wrote to the shared status file (nil without an app group or file).
    static var sharedStatus: String? {
        let group = ProcessInfo.processInfo.environment["MADEIRA_VPN_APP_GROUP"] ?? "group.dfbc88d056a46f1b.1"
        guard let folder = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group),
              let data = try? Data(contentsOf: folder.appendingPathComponent("madeira-tunnel-status.txt")) else { return nil }
        return String(decoding: data, as: UTF8.self)
    }

    /// Creates or reuses the VPN configuration and starts the tunnel; `completion(true, ...)` when it reports
    /// connected, `completion(false, why)` on any error or after `timeout` seconds. Never throws, never blocks.
    static func start(timeout: TimeInterval = 10, completion: @escaping @MainActor (Bool, String) -> Void) {
        NETunnelProviderManager.loadAllFromPreferences { managers, error in
            Task { @MainActor in
                if let error { completion(false, "load: \(error.localizedDescription)"); return }
                let manager = managers?.first(where: {
                    ($0.protocolConfiguration as? NETunnelProviderProtocol)?.providerBundleIdentifier == providerBundleID
                }) ?? NETunnelProviderManager()
                let proto = NETunnelProviderProtocol()
                proto.providerBundleIdentifier = providerBundleID
                proto.serverAddress = "10.7.0.1"
                manager.protocolConfiguration = proto
                manager.localizedDescription = "Madeira"
                manager.isEnabled = true
                manager.saveToPreferences { error in
                    Task { @MainActor in
                        if let error { completion(false, "save: \(error.localizedDescription)"); return }
                        // iOS wants a fresh load after the first save before the tunnel can start.
                        manager.loadFromPreferences { error in
                            Task { @MainActor in
                                if let error { completion(false, "reload: \(error.localizedDescription)"); return }
                                do { try manager.connection.startVPNTunnel() }
                                catch { completion(false, "start: \(error.localizedDescription)"); return }
                                waitUntilConnected(manager.connection, started: Date(), until: Date().addingTimeInterval(timeout), completion)
                            }
                        }
                    }
                }
            }
        }
    }

    /// Turns the tunnel off (nothing happens when it was never created).
    static func stop() {
        NETunnelProviderManager.loadAllFromPreferences { managers, _ in
            for m in managers ?? [] where (m.protocolConfiguration as? NETunnelProviderProtocol)?.providerBundleIdentifier == providerBundleID {
                m.connection.stopVPNTunnel()
            }
        }
    }

    @MainActor private static func waitUntilConnected(_ connection: NEVPNConnection, started: Date, until deadline: Date,
                                                      _ completion: @escaping @MainActor (Bool, String) -> Void) {
        switch connection.status {
        case .connected: completion(true, "connected \(sharedStatus.map { "(\($0))" } ?? "")")
        case .invalid, .disconnected where Date().timeIntervalSince(started) > 1:
            // A start that fell back to disconnected after its first second is a refusal (no profile, no entitlement).
            completion(false, "tunnel stopped: \(connection.status.rawValue) \(sharedStatus ?? "")")
        default:
            if Date() > deadline { completion(false, "timed out (status \(connection.status.rawValue)) \(sharedStatus ?? "")"); return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                MainActor.assumeIsolated { waitUntilConnected(connection, started: started, until: deadline, completion) }
            }
        }
    }
}
