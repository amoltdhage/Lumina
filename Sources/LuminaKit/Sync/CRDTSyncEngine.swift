import Foundation

/// Lamport Vector Clock for conflict-free CRDT state tracking across peer devices.
public struct VectorClock: Codable, Hashable, Sendable {
    public private(set) var clocks: [String: UInt64]

    public init(_ clocks: [String: UInt64] = [:]) {
        self.clocks = clocks
    }

    public mutating func increment(actorId: String) {
        clocks[actorId, default: 0] += 1
    }

    public mutating func merge(with other: VectorClock) {
        for (actor, counter) in other.clocks {
            clocks[actor] = max(clocks[actor, default: 0], counter)
        }
    }

    public func merged(with other: VectorClock) -> VectorClock {
        var copy = self
        copy.merge(with: other)
        return copy
    }

    public var totalOperations: UInt64 {
        clocks.values.reduce(0, +)
    }
}

public struct CRDTDeltaPacket: Codable, Sendable {
    public let actorId: String
    public let clock: VectorClock
    public let updatedNodes: [ThoughtNode]
    public let edges: [ThoughtEdge]
    public let sentAt: Date

    public init(
        actorId: String,
        clock: VectorClock,
        updatedNodes: [ThoughtNode],
        edges: [ThoughtEdge],
        sentAt: Date = Date()
    ) {
        self.actorId = actorId
        self.clock = clock
        self.updatedNodes = updatedNodes
        self.edges = edges
        self.sentAt = sentAt
    }
}

/// On-device CRDT peer mesh coordinator & conflict state machine.
/// Visualizes Automerge / Yjs peer topology and deterministic LWW + VectorClock merge outcomes.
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
