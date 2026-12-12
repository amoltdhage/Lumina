import Foundation

/// On-device CRDT peer mesh coordinator & conflict state machine.
/// Visualizes Automerge / Yjs peer topology and deterministic merge outcomes.
public struct CRDTSyncEngine: Sendable {
    public init() {}

    public func defaultPeers(nodeCount: Int) -> [PeerDevice] {
        let now = Date()
        return [
            PeerDevice(
                id: "peer-iphone",
                name: "iPhone 15 Pro",
                deviceIcon: "iphone",
                transport: .webRTC,
                state: .synced,
                latencyMs: 14,
                lastSeen: now,
                crdtVersion: UInt64(nodeCount * 3 + 12)
            ),
            PeerDevice(
                id: "peer-macbook",
                name: "MacBook Pro M3",
                deviceIcon: "laptopcomputer",
                transport: .localLAN,
                state: .synced,
                latencyMs: 4,
                lastSeen: now.addingTimeInterval(-3),
                crdtVersion: UInt64(nodeCount * 3 + 12)
            ),
            PeerDevice(
                id: "peer-vision",
                name: "Apple Vision Pro",
                deviceIcon: "visionpro",
                transport: .localLAN,
                state: .pending,
                latencyMs: 9,
                lastSeen: now.addingTimeInterval(-18),
                crdtVersion: UInt64(max(1, nodeCount * 3 + 9))
            )
        ]
    }

    public func mergeText(local: String, remote: String, strategy: MergeStrategy) -> String {
        switch strategy {
        case .autoCRDT:
            if local == remote { return local }
            if remote.contains(local) { return remote }
            if local.contains(remote) { return local }
            return "\(local)\n\n[Merged Peer Edit]\n\(remote)"
        case .keepLocal:
            return local
        case .acceptRemote:
            return remote
        }
    }

    public enum MergeStrategy: Sendable {
        case autoCRDT
        case keepLocal
        case acceptRemote
    }
}
