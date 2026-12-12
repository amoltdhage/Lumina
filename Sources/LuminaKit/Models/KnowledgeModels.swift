import Foundation
import simd

public enum NodeKind: String, Codable, CaseIterable, Sendable, Identifiable {
    case note = "Note"
    case pdf = "Pdf"
    case code = "Code"
    case audio = "Audio"
    case web = "Web"
    case person = "Person"
    case concept = "Concept"
    case synthesis = "Synthesis"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .note: return "Note"
        case .pdf: return "PDF"
        case .code: return "Code"
        case .audio: return "Audio"
        case .web: return "Web"
        case .person: return "Person"
        case .concept: return "Concept"
        case .synthesis: return "Synthesis"
        }
    }

    public var symbolName: String {
        switch self {
        case .note: return "doc.text.fill"
        case .pdf: return "doc.richtext.fill"
        case .code: return "chevron.left.forwardslash.chevron.right"
        case .audio: return "waveform"
        case .web: return "globe"
        case .person: return "person.crop.circle.fill"
        case .concept: return "sparkles"
        case .synthesis: return "brain.head.profile"
        }
    }
}

public enum EdgeKind: String, Codable, CaseIterable, Sendable {
    case semanticSimilarity = "SemanticSimilarity"
    case explicitLink = "ExplicitLink"
    case temporalProximity = "TemporalProximity"
    case citation = "Citation"
    case coReference = "CoReference"
    case causal = "Causal"

    public var displayName: String {
        switch self {
        case .semanticSimilarity: return "Semantic"
        case .explicitLink: return "Explicit"
        case .temporalProximity: return "Temporal"
        case .citation: return "Citation"
        case .coReference: return "Co-Ref"
        case .causal: return "Causal"
        }
    }
}

public struct NodeMetadata: Codable, Hashable, Sendable {
    public var sourcePath: String?
    public var pageRange: String?
    public var language: String?
    public var durationMs: UInt64?
    public var tags: [String]
    public var author: String?

    public init(
        sourcePath: String? = nil,
        pageRange: String? = nil,
        language: String? = nil,
        durationMs: UInt64? = nil,
        tags: [String] = [],
        author: String? = nil
    ) {
        self.sourcePath = sourcePath
        self.pageRange = pageRange
        self.language = language
        self.durationMs = durationMs
        self.tags = tags
        self.author = author
    }
}

public struct ThoughtNode: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public var kind: NodeKind
    public var title: String
    public var content: String
    public var embedding: [Float]
    public var metadata: NodeMetadata
    public var createdAt: Date
    public var updatedAt: Date
    public var version: UInt64
    public var branchId: String

    public init(
        id: String = UUID().uuidString,
        kind: NodeKind,
        title: String,
        content: String,
        embedding: [Float] = [],
        metadata: NodeMetadata = NodeMetadata(),
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        version: UInt64 = 1,
        branchId: String = "main"
    ) {
        self.id = id
        self.kind = kind
        self.title = title
        self.content = content
        self.embedding = embedding
        self.metadata = metadata
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.version = version
        self.branchId = branchId
    }
}

public struct ThoughtEdge: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public var source: String
    public var target: String
    public var kind: EdgeKind
    public var weight: Float
    public var createdAt: Date

    public init(
        id: String = UUID().uuidString,
        source: String,
        target: String,
        kind: EdgeKind,
        weight: Float,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.source = source
        self.target = target
        self.kind = kind
        self.weight = min(max(weight, 0.0), 1.0)
        self.createdAt = createdAt
    }
}

public struct SearchResult: Identifiable, Hashable, Sendable {
    public var id: String { node.id }
    public let node: ThoughtNode
    public let score: Float
    public let vectorSimilarity: Float
    public let bm25Score: Float

    public init(node: ThoughtNode, score: Float, vectorSimilarity: Float, bm25Score: Float) {
        self.node = node
        self.score = score
        self.vectorSimilarity = vectorSimilarity
        self.bm25Score = bm25Score
    }
}

public struct LayoutPos: Identifiable, Hashable, Sendable {
    public var id: String { nodeId }
    public let nodeId: String
    public var position: SIMD3<Float>
    public var velocity: SIMD3<Float>
    public var mass: Float

    public init(
        nodeId: String,
        position: SIMD3<Float>,
        velocity: SIMD3<Float> = .zero,
        mass: Float = 1.0
    ) {
        self.nodeId = nodeId
        self.position = position
        self.velocity = velocity
        self.mass = mass
    }
}

public struct Citation: Identifiable, Hashable, Sendable {
    public var id: String { nodeId }
    public let nodeId: String
    public let title: String
    public let kind: NodeKind
    public let excerpt: String
    public let relevance: Float
    public let sourceBadge: String

    public init(
        nodeId: String,
        title: String,
        kind: NodeKind,
        excerpt: String,
        relevance: Float,
        sourceBadge: String
    ) {
        self.nodeId = nodeId
        self.title = title
        self.kind = kind
        self.excerpt = excerpt
        self.relevance = relevance
        self.sourceBadge = sourceBadge
    }
}

public struct AiResponse: Sendable {
    public let answer: String
    public let citations: [Citation]
    public let confidence: Float
    public let modelName: String
    public let latencyMs: Int

    public init(
        answer: String,
        citations: [Citation],
        confidence: Float,
        modelName: String,
        latencyMs: Int
    ) {
        self.answer = answer
        self.citations = citations
        self.confidence = confidence
        self.modelName = modelName
        self.latencyMs = latencyMs
    }
}

public enum LocalLLMModel: String, CaseIterable, Identifiable, Sendable {
    case gemma2B = "Gemma 2B (Q4_K_M)"
    case phi3Mini = "Phi-3 Mini 3.8B (Metal)"
    case qwen25 = "Qwen 2.5 1.5B (Fast)"

    public var id: String { rawValue }

    public var contextWindow: Int {
        switch self {
        case .gemma2B: return 8192
        case .phi3Mini: return 4096
        case .qwen25: return 8192
        }
    }

    public var footprintLabel: String {
        switch self {
        case .gemma2B: return "1.6 GB · Metal"
        case .phi3Mini: return "2.3 GB · Metal"
        case .qwen25: return "1.1 GB · Metal"
        }
    }
}

public enum IngestStage: String, CaseIterable, Sendable {
    case extracting = "Extracting text"
    case chunking = "Chunking structure"
    case embedding = "Computing bge-small embeddings"
    case graphing = "Linking semantic neighbors"
    case syncing = "Appending CRDT delta"
    case complete = "Indexed in graph"
}

public struct IngestProgress: Sendable {
    public let stage: IngestStage
    public let progress: Double
    public let createdNode: ThoughtNode?

    public init(stage: IngestStage, progress: Double, createdNode: ThoughtNode? = nil) {
        self.stage = stage
        self.progress = min(max(progress, 0.0), 1.0)
        self.createdNode = createdNode
    }
}

public enum PeerTransport: String, Codable, Sendable {
    case webRTC = "WebRTC"
    case localLAN = "LAN"
    case relay = "Relay"
}

public enum PeerNodeState: String, Codable, Sendable {
    case synced = "Synced"
    case pending = "Pending"
    case conflict = "Conflict"
    case localOnly = "Local-only"
}

public struct PeerDevice: Identifiable, Hashable, Sendable {
    public let id: String
    public var name: String
    public var deviceIcon: String
    public var transport: PeerTransport
    public var state: PeerNodeState
    public var latencyMs: Int
    public var lastSeen: Date
    public var crdtVersion: UInt64

    public init(
        id: String,
        name: String,
        deviceIcon: String,
        transport: PeerTransport,
        state: PeerNodeState,
        latencyMs: Int,
        lastSeen: Date = Date(),
        crdtVersion: UInt64
    ) {
        self.id = id
        self.name = name
        self.deviceIcon = deviceIcon
        self.transport = transport
        self.state = state
        self.latencyMs = latencyMs
        self.lastSeen = lastSeen
        self.crdtVersion = crdtVersion
    }
}

public struct SyncConflict: Identifiable, Hashable, Sendable {
    public let id: String
    public let nodeId: String
    public let nodeTitle: String
    public let localDevice: String
    public let remoteDevice: String
    public let localExcerpt: String
    public let remoteExcerpt: String
    public let timestamp: Date

    public init(
        id: String = UUID().uuidString,
        nodeId: String,
        nodeTitle: String,
        localDevice: String,
        remoteDevice: String,
        localExcerpt: String,
        remoteExcerpt: String,
        timestamp: Date = Date()
    ) {
        self.id = id
        self.nodeId = nodeId
        self.nodeTitle = nodeTitle
        self.localDevice = localDevice
        self.remoteDevice = remoteDevice
        self.localExcerpt = localExcerpt
        self.remoteExcerpt = remoteExcerpt
        self.timestamp = timestamp
    }
}

public struct SyncStatus: Sendable {
    public var connectedPeers: Int
    public var syncedCount: Int
    public var pendingCount: Int
    public var conflictCount: Int
    public var docsCount: Int
    public var codeCount: Int
    public var audioCount: Int
    public var lastSyncDate: Date
    public var isContinuousEnabled: Bool

    public var syncedPercentage: Int {
        let total = max(syncedCount + pendingCount + conflictCount, 1)
        return Int((Double(syncedCount) / Double(total) * 100.0).rounded())
    }

    public init(
        connectedPeers: Int,
        syncedCount: Int,
        pendingCount: Int,
        conflictCount: Int,
        docsCount: Int,
        codeCount: Int,
        audioCount: Int,
        lastSyncDate: Date = Date(),
        isContinuousEnabled: Bool = true
    ) {
        self.connectedPeers = connectedPeers
        self.syncedCount = syncedCount
        self.pendingCount = pendingCount
        self.conflictCount = conflictCount
        self.docsCount = docsCount
        self.codeCount = codeCount
        self.audioCount = audioCount
        self.lastSyncDate = lastSyncDate
        self.isContinuousEnabled = isContinuousEnabled
    }
}

public struct GraphBranch: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let name: String
    public let parentBranchId: String?
    public let branchedAt: Date
    public let createdAt: Date

    public init(
        id: String = UUID().uuidString,
        name: String,
        parentBranchId: String? = "main",
        branchedAt: Date,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.parentBranchId = parentBranchId
        self.branchedAt = branchedAt
        self.createdAt = createdAt
    }
}

public struct TimelineActivity: Sendable {
    public let visibleNodes: Int
    public let ghostNodes: Int
    public let visibleEdges: Int
    public let activeSessions: Int

    public init(visibleNodes: Int, ghostNodes: Int, visibleEdges: Int, activeSessions: Int) {
        self.visibleNodes = visibleNodes
        self.ghostNodes = ghostNodes
        self.visibleEdges = visibleEdges
        self.activeSessions = activeSessions
    }
}
