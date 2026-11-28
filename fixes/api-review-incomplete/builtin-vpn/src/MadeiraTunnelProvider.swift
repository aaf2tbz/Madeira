// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright 2026 ft7t8drgwf-wq
// Madeira Converter Exception: see LICENSE-EXCEPTION.md

import Foundation
import NetworkExtension

/// (builtin-vpn) Madeira's own packet tunnel, the extension behind env.MADEIRA_BUILTIN_VPN = 1 (BuiltinVPN.swift
/// starts it; it is never started otherwise). It does what LocalDevVPN's loopback does for JIT setup and signing
/// refresh and nothing more: it claims one address, 10.7.0.1, and turns every packet sent there back at this
/// device (PacketReflect.swift). Every other address keeps its normal route, so no other traffic enters the tunnel.
/// Our own design.
final class MadeiraTunnelProvider: NEPacketTunnelProvider {
    /// This device's address inside the tunnel. LoopbackProbe accepts a VPN interface whose address starts 10.7.
    private static let deviceAddress = "10.7.1.1"
    private let lock = NSLock()
    private var running = false

    override func startTunnel(options: [String: NSObject]?, completionHandler: @escaping (Error?) -> Void) {
        let settings = NEPacketTunnelNetworkSettings(tunnelRemoteAddress: "127.0.0.1")
        let ipv4 = NEIPv4Settings(addresses: [Self.deviceAddress], subnetMasks: ["255.255.0.0"])
        ipv4.includedRoutes = [NEIPv4Route(destinationAddress: "10.7.0.1", subnetMask: "255.255.255.255")]
        settings.ipv4Settings = ipv4
        settings.mtu = 1400
        setTunnelNetworkSettings(settings) { [weak self] error in
            guard let self else { completionHandler(error); return }
            if error == nil {
                self.setRunning(true)
                self.pump()
                self.publish("up")
            } else {
                self.publish("failed: \(error?.localizedDescription ?? "?")")
            }
            completionHandler(error)
        }
    }

    override func stopTunnel(with reason: NEProviderStopReason, completionHandler: @escaping () -> Void) {
        setRunning(false)
        publish("stopped (\(reason.rawValue))")
        completionHandler()
    }

    /// The app asks "status" and gets the last word the tunnel wrote.
    override func handleAppMessage(_ messageData: Data, completionHandler: ((Data?) -> Void)?) {
        completionHandler?(Data(status.utf8))
    }

    private func setRunning(_ value: Bool) { lock.lock(); running = value; lock.unlock() }
    private var isRunning: Bool { lock.lock(); defer { lock.unlock() }; return running }

    private func pump() {
        packetFlow.readPackets { [weak self] packets, protocols in
            guard let self, self.isRunning else { return }
            var out: [Data] = [], outProtocols: [NSNumber] = []
            for (i, packet) in packets.enumerated() {
                if let turned = PacketReflect.reflect(packet) { out.append(turned); outProtocols.append(protocols[i]) }
            }
            if !out.isEmpty { self.packetFlow.writePackets(out, withProtocols: outProtocols) }
            self.pump()
        }
    }

    // MARK: status for the app

    private var lastStatus = "starting"
    /// Read on the message queue, written on the tunnel queue: both go through `lock`.
    private var status: String { lock.lock(); defer { lock.unlock() }; return lastStatus }
    /// Where the app and this extension share a small status file: the first app group of the signing
    /// profile (env MADEIRA_VPN_APP_GROUP overrides). Without a group the app uses its message above.
    private func publish(_ text: String) {
        lock.lock(); lastStatus = text; lock.unlock()
        let group = ProcessInfo.processInfo.environment["MADEIRA_VPN_APP_GROUP"] ?? "group.dfbc88d056a46f1b.1"
        guard let folder = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group) else { return }
        try? Data(text.utf8).write(to: folder.appendingPathComponent("madeira-tunnel-status.txt"), options: .atomic)
    }
}
