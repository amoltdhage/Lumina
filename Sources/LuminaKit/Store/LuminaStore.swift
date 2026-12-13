import Foundation

/// Persistent on-device knowledge graph repository with encrypted disk storage and curated demo corpus.
@MainActor
public final class LuminaStore: ObservableObject {
    @Published public private(set) var nodes: [ThoughtNode] = []
    @Published public private(set) var edges: [ThoughtEdge] = []
    @Published public private(set) var peers: [PeerDevice] = []
    @Published public private(set) var conflicts: [SyncConflict] = []
    @Published public private(set) var branches: [GraphBranch] = []
    @Published public var activeBranchId: String = "main"
    @Published public private(set) var vectorClock = VectorClock(["local-device": 1])

    private let embedder = LocalEmbedder()
    private let searchEngine = HybridSearchEngine()
    private let ragEngine = LocalRAGEngine()
    private let ingestPipeline = IngestPipeline()
    private let crdtEngine = CRDTSyncEngine()
    private let layoutEngine = ForceLayoutEngine()
    private let storageURL: URL?
    private let sqliteStore: SQLiteGraphStore?
    private let localActorId = "local-device"

    public init(storageURL: URL? = nil, seedDemoIfEmpty: Bool = true) {
        self.storageURL = storageURL
        if let storageURL, ["sqlite", "db"].contains(storageURL.pathExtension.lowercased()) {
            self.sqliteStore = try? SQLiteGraphStore(databaseURL: storageURL)
        } else {
            self.sqliteStore = nil
        }

        if let sqliteStore, let loaded = try? sqliteStore.loadAll(), !loaded.nodes.isEmpty {
            self.nodes = loaded.nodes
            self.edges = loaded.edges
            self.branches = loaded.branches.isEmpty ? [Self.defaultMainBranch()] : loaded.branches
        } else if let storageURL, self.sqliteStore == nil, let loaded = Self.loadFromDisk(at: storageURL), !loaded.nodes.isEmpty {
            self.nodes = loaded.nodes
            self.edges = loaded.edges
            self.branches = loaded.branches.isEmpty ? [Self.defaultMainBranch()] : loaded.branches
        } else if seedDemoIfEmpty {
            seedDemoBrain()
            persist()
        }
        self.peers = crdtEngine.defaultPeers(nodeCount: nodes.count)
        self.conflicts = Self.seedDemoConflicts(from: nodes)
    }

    public static func defaultStorageURL() -> URL {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let dir = support.appendingPathComponent("LuminaVault", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("lumina_graph.sqlite")
    }

    public func search(_ query: String, kinds: Set<NodeKind> = Set(NodeKind.allCases), cutoffDate: Date? = nil, limit: Int = 20) -> [SearchResult] {
        let branchNodes = nodes.filter { $0.branchId == activeBranchId || $0.branchId == "main" }
        return searchEngine.search(query: query, in: branchNodes, allowedKinds: kinds, cutoffDate: cutoffDate, limit: limit)
    }

    public func neighbors(of nodeId: String) -> [ThoughtEdge] {
        edges.filter { $0.source == nodeId || $0.target == nodeId }
    }

    public func connectedNodes(for nodeId: String) -> [ThoughtNode] {
        let neighborIds = Set(neighbors(of: nodeId).map { $0.source == nodeId ? $0.target : $0.source })
        return nodes.filter { neighborIds.contains($0.id) }
    }

    public func ask(_ question: String, model: LocalLLMModel, contextIds: [String] = []) -> AiResponse {
        ragEngine.ask(question: question, model: model, nodes: nodes, explicitContextIds: contextIds)
    }

    public func ingest(kind: NodeKind, title: String, content: String, metadata: NodeMetadata) -> ThoughtNode {
        let built = ingestPipeline.buildNodeAndEdges(
            kind: kind,
            title: title,
            content: content,
            metadata: metadata,
            existingNodes: nodes,
            branchId: activeBranchId
        )
        nodes.insert(built.node, at: 0)
        edges.append(contentsOf: built.edges)
        vectorClock.increment(actorId: localActorId)
        markPendingSync()
        persist()
        return built.node
    }

    public func updateNode(id: String, title: String, content: String, tags: [String]) {
        guard let idx = nodes.firstIndex(where: { $0.id == id }) else { return }
        nodes[idx].title = title
        nodes[idx].content = content
        nodes[idx].metadata.tags = tags
        nodes[idx].embedding = embedder.embed("\(title)\n\(content)\n\(tags.joined(separator: " "))")
        nodes[idx].updatedAt = Date()
        nodes[idx].version += 1
        vectorClock.increment(actorId: localActorId)
        markPendingSync()
        persist()
    }

    public func deleteNode(id: String) {
        nodes.removeAll { $0.id == id }
        edges.removeAll { $0.source == id || $0.target == id }
        conflicts.removeAll { $0.nodeId == id }
        try? sqliteStore?.deleteNode(id: id)
        vectorClock.increment(actorId: localActorId)
        persist()
    }

    public func exportCRDTDelta() -> CRDTDeltaPacket {
        CRDTDeltaPacket(
            actorId: localActorId,
            clock: vectorClock,
            updatedNodes: nodes,
            edges: edges
        )
    }

    public func mergeCRDTDelta(_ packet: CRDTDeltaPacket) {
        vectorClock.merge(with: packet.clock)
        for remoteNode in packet.updatedNodes {
            if let idx = nodes.firstIndex(where: { $0.id == remoteNode.id }) {
                if remoteNode.version > nodes[idx].version || remoteNode.updatedAt > nodes[idx].updatedAt {
                    nodes[idx] = remoteNode
                }
            } else {
                nodes.append(remoteNode)
            }
        }
        let existingEdgeIds = Set(edges.map(\.id))
        for remoteEdge in packet.edges where !existingEdgeIds.contains(remoteEdge.id) {
            edges.append(remoteEdge)
        }
        persist()
    }

    public func linkNodes(sourceId: String, targetId: String, kind: EdgeKind = .explicitLink, weight: Float = 0.88) {
        guard sourceId != targetId else { return }
        let alreadyExists = edges.contains {
            ($0.source == sourceId && $0.target == targetId) || ($0.source == targetId && $0.target == sourceId)
        }
        guard !alreadyExists else { return }
        edges.append(ThoughtEdge(source: sourceId, target: targetId, kind: kind, weight: weight))
        persist()
    }

    public func saveSynthesis(question: String, answer: String, citations: [Citation]) -> ThoughtNode {
        let title = question.count > 42 ? String(question.prefix(39)) + "..." : question
        let metadata = NodeMetadata(tags: ["synthesis", "ai-rag"], author: "Lumina Local AI")
        let embedding = embedder.embed("\(title)\n\(answer)")
        let synthesisNode = ThoughtNode(
            kind: .synthesis,
            title: title,
            content: answer,
            embedding: embedding,
            metadata: metadata,
            branchId: activeBranchId
        )
        nodes.insert(synthesisNode, at: 0)
        for citation in citations {
            edges.append(ThoughtEdge(source: synthesisNode.id, target: citation.nodeId, kind: .citation, weight: max(0.75, citation.relevance)))
        }
        markPendingSync()
        persist()
        return synthesisNode
    }

    public func createBranch(name: String, at date: Date) -> GraphBranch {
        let branch = GraphBranch(name: name, parentBranchId: activeBranchId, branchedAt: date)
        branches.append(branch)
        activeBranchId = branch.id
        persist()
        return branch
    }

    public func switchBranch(_ branchId: String) {
        activeBranchId = branchId
    }

    public func timelineActivity(at cutoffDate: Date) -> TimelineActivity {
        let visible = nodes.filter { $0.createdAt <= cutoffDate }
        let visibleIds = Set(visible.map(\.id))
        let visibleEdges = edges.filter { visibleIds.contains($0.source) && visibleIds.contains($0.target) }
        let uniqueDays = Set(visible.map { Calendar.current.startOfDay(for: $0.createdAt) }).count
        return TimelineActivity(
            visibleNodes: visible.count,
            ghostNodes: max(0, nodes.count - visible.count),
            visibleEdges: visibleEdges.count,
            activeSessions: max(1, uniqueDays)
        )
    }

    public func syncStatus(isContinuous: Bool = true) -> SyncStatus {
        let syncedPeers = peers.filter { $0.state == .synced }.count
        let pendingPeers = peers.filter { $0.state == .pending }.count
        let docs = nodes.filter { $0.kind == .pdf || $0.kind == .note || $0.kind == .web || $0.kind == .synthesis }.count
        let code = nodes.filter { $0.kind == .code }.count
        let audio = nodes.filter { $0.kind == .audio }.count
        let pendingCount = pendingPeers * 2
        let conflictCount = conflicts.count
        let syncedNodes = max(0, nodes.count - pendingCount - conflictCount)

        return SyncStatus(
            connectedPeers: syncedPeers + pendingPeers,
            syncedCount: syncedNodes,
            pendingCount: pendingCount,
            conflictCount: conflictCount,
            docsCount: docs,
            codeCount: code,
            audioCount: audio,
            lastSyncDate: Date(),
            isContinuousEnabled: isContinuous
        )
    }

    public func triggerSyncNow() {
        let latestVersion = UInt64(nodes.count * 3 + 14)
        for i in peers.indices {
            peers[i].state = .synced
            peers[i].lastSeen = Date()
            peers[i].crdtVersion = latestVersion
        }
    }

    public func resolveConflict(_ conflict: SyncConflict, strategy: CRDTSyncEngine.MergeStrategy) {
        if let idx = nodes.firstIndex(where: { $0.id == conflict.nodeId }) {
            nodes[idx].content = crdtEngine.mergeText(
                local: conflict.localExcerpt,
                remote: conflict.remoteExcerpt,
                strategy: strategy
            )
            nodes[idx].updatedAt = Date()
            nodes[idx].version += 1
        }
        conflicts.removeAll { $0.id == conflict.id }
        triggerSyncNow()
        persist()
    }

    public func computeInitialLayout() -> [LayoutPos] {
        layoutEngine.relax(nodes: nodes, edges: edges, iterations: 80)
    }

    public func restoreDemoBrain() {
        seedDemoBrain()
        peers = crdtEngine.defaultPeers(nodeCount: nodes.count)
        conflicts = Self.seedDemoConflicts(from: nodes)
        persist()
    }

    private func markPendingSync() {
        if let idx = peers.firstIndex(where: { $0.id == "peer-vision" }) {
            peers[idx].state = .pending
        }
    }

    private func persist() {
        if let sqliteStore {
            try? sqliteStore.clearAll()
            for branch in branches { try? sqliteStore.upsertBranch(branch) }
            for node in nodes { try? sqliteStore.upsertNode(node) }
            for edge in edges { try? sqliteStore.upsertEdge(edge) }
            return
        }
        guard let storageURL else { return }
        let snapshot = PersistedGraph(nodes: nodes, edges: edges, branches: branches)
        if let data = try? JSONEncoder().encode(snapshot) {
            try? data.write(to: storageURL, options: [.atomic, .completeFileProtectionUnlessOpen])
        }
    }

    private static func loadFromDisk(at url: URL) -> PersistedGraph? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(PersistedGraph.self, from: data)
    }

    private static func defaultMainBranch() -> GraphBranch {
        GraphBranch(
            id: "main",
            name: "main",
            parentBranchId: nil,
            branchedAt: Date().addingTimeInterval(-86400 * 180)
        )
    }

    private func seedDemoBrain() {
        let now = Date()
        func daysAgo(_ days: Double) -> Date { now.addingTimeInterval(-86400 * days) }

        func makeNode(
            id: String,
            kind: NodeKind,
            title: String,
            content: String,
            metadata: NodeMetadata,
            daysBack: Double
        ) -> ThoughtNode {
            let date = daysAgo(daysBack)
            let vec = embedder.embed("\(title)\n\(content)\n\(metadata.tags.joined(separator: " "))")
            return ThoughtNode(
                id: id,
                kind: kind,
                title: title,
                content: content,
                embedding: vec,
                metadata: metadata,
                createdAt: date,
                updatedAt: date,
                version: 3,
                branchId: "main"
            )
        }

        let seededNodes: [ThoughtNode] = [
            makeNode(
                id: "n-swift-concurrency",
                kind: .pdf,
                title: "Swift 6 Concurrency Guide",
                content: "Strict concurrency checking enforces data-race safety via @MainActor isolation, nonisolated async functions, and Sendable value types. Actors serialize mutable state at runtime while structured TaskGroups coordinate parallel work.",
                metadata: NodeMetadata(sourcePath: "Docs/Swift6-Concurrency.pdf", pageRange: "12–14", tags: ["swift", "concurrency", "actor"]),
                daysBack: 95
            ),
            makeNode(
                id: "n-rust-sendable",
                kind: .code,
                title: "Rust Sendable Deep Dive",
                content: "pub struct GraphEngine: Send + Sync. Rust verifies Send and Sync trait bounds at compile time, preventing shared mutable aliasing across threads before FFI boundaries via uniffi.",
                metadata: NodeMetadata(sourcePath: "core/src/lib.rs:45", language: "Rust", tags: ["rust", "send", "uniffi"]),
                daysBack: 64
            ),
            makeNode(
                id: "n-concurrency-comp",
                kind: .note,
                title: "Concurrency Comparison",
                content: "Swift isolates mutable actor state by default with runtime executor hops, whereas Rust requires explicit Send and Sync ownership bounds checked statically at compile time.",
                metadata: NodeMetadata(tags: ["swift", "rust", "synthesis"], author: "You"),
                daysBack: 11
            ),
            makeNode(
                id: "n-metal-shader",
                kind: .code,
                title: "Metal Force-Directed Shader",
                content: "kernel void force_directed_layout computes Coulomb repulsion, Hooke spring attraction along graph edges, and center gravity at 120fps on iPhone 15 Pro GPU.",
                metadata: NodeMetadata(sourcePath: "Shaders/GraphLayout.metal", language: "Metal", tags: ["metal", "gpu", "120fps"]),
                daysBack: 48
            ),
            makeNode(
                id: "n-automerge-crdt",
                kind: .concept,
                title: "Automerge CRDT Mesh",
                content: "Conflict-free replicated data types merge offline edits from iPhone, MacBook, and Vision Pro over encrypted WebRTC data channels and local LAN Bonjour relays.",
                metadata: NodeMetadata(tags: ["crdt", "automerge", "webrtc"]),
                daysBack: 40
            ),
            makeNode(
                id: "n-wwdc-platforms",
                kind: .pdf,
                title: "WWDC24 Platforms State of Union",
                content: "Spatial computing with visionOS RealityKit Volumes, Swift 6 language mode, and Apple Intelligence on-device foundation models running natively on Apple Silicon.",
                metadata: NodeMetadata(sourcePath: "WWDC24/StateOfUnion.pdf", pageRange: "4–9", tags: ["visionos", "realitykit", "apple-silicon"]),
                daysBack: 28
            ),
            makeNode(
                id: "n-auth-standup",
                kind: .audio,
                title: "Team standup - Auth refactor",
                content: "Whisper transcript: Moving session encryption keys into Secure Enclave and replacing REST polling with WebRTC peer state deltas for instant CRDT sync.",
                metadata: NodeMetadata(durationMs: 412_000, tags: ["audio", "security", "webrtc"]),
                daysBack: 19
            ),
            makeNode(
                id: "n-sqlite-vec",
                kind: .web,
                title: "sqlite-vec Hybrid ANN + BM25",
                content: "Combining 384-dim bge-small cosine vector distance (0.7 weight) with SQLite FTS5 BM25 lexical ranking (0.3 weight) achieves sub-50ms query latency on 100k nodes.",
                metadata: NodeMetadata(sourcePath: "https://alexgarcia.xyz/sqlite-vec", tags: ["sqlite", "vector", "bm25"]),
                daysBack: 14
            ),
            makeNode(
                id: "n-llama-rag",
                kind: .synthesis,
                title: "Local RAG Citation Architecture",
                content: "Grounded local LLM inference using Gemma 2B and Phi-3 via llama.cpp Metal acceleration. Every response attaches verifiable node IDs and relevance scores.",
                metadata: NodeMetadata(tags: ["llm", "rag", "gemma", "phi3"]),
                daysBack: 5
            ),
            makeNode(
                id: "n-project-notes",
                kind: .note,
                title: "Project Notes — Spatial UX",
                content: "Bioluminescent OLED Void canvas (#000000) keeps focus on glassmorphism spheres, curved Bezier edges, and haptic temporal scrubbing.",
                metadata: NodeMetadata(tags: ["design", "spatial", "oled"]),
                daysBack: 2
            )
        ]

        let seededEdges: [ThoughtEdge] = [
            ThoughtEdge(source: "n-swift-concurrency", target: "n-concurrency-comp", kind: .explicitLink, weight: 0.94, createdAt: daysAgo(11)),
            ThoughtEdge(source: "n-rust-sendable", target: "n-concurrency-comp", kind: .explicitLink, weight: 0.92, createdAt: daysAgo(11)),
            ThoughtEdge(source: "n-swift-concurrency", target: "n-rust-sendable", kind: .semanticSimilarity, weight: 0.87, createdAt: daysAgo(64)),
            ThoughtEdge(source: "n-metal-shader", target: "n-wwdc-platforms", kind: .semanticSimilarity, weight: 0.84, createdAt: daysAgo(28)),
            ThoughtEdge(source: "n-metal-shader", target: "n-project-notes", kind: .causal, weight: 0.89, createdAt: daysAgo(2)),
            ThoughtEdge(source: "n-automerge-crdt", target: "n-auth-standup", kind: .coReference, weight: 0.81, createdAt: daysAgo(19)),
            ThoughtEdge(source: "n-automerge-crdt", target: "n-rust-sendable", kind: .semanticSimilarity, weight: 0.78, createdAt: daysAgo(40)),
            ThoughtEdge(source: "n-sqlite-vec", target: "n-llama-rag", kind: .causal, weight: 0.95, createdAt: daysAgo(5)),
            ThoughtEdge(source: "n-concurrency-comp", target: "n-llama-rag", kind: .citation, weight: 0.76, createdAt: daysAgo(5)),
            ThoughtEdge(source: "n-wwdc-platforms", target: "n-project-notes", kind: .temporalProximity, weight: 0.79, createdAt: daysAgo(2)),
            ThoughtEdge(source: "n-sqlite-vec", target: "n-rust-sendable", kind: .semanticSimilarity, weight: 0.72, createdAt: daysAgo(14))
        ]

        self.nodes = seededNodes
        self.edges = seededEdges
        self.branches = [Self.defaultMainBranch()]
        self.activeBranchId = "main"
    }

    private static func seedDemoConflicts(from nodes: [ThoughtNode]) -> [SyncConflict] {
        guard let projectNotes = nodes.first(where: { $0.id == "n-project-notes" }) else {
            return []
        }
        return [
            SyncConflict(
                nodeId: projectNotes.id,
                nodeTitle: projectNotes.title,
                localDevice: "iPhone 15 Pro",
                remoteDevice: "MacBook Pro M3",
                localExcerpt: "Bioluminescent OLED Void canvas (#000000) keeps focus on glassmorphism spheres, curved Bezier edges, and haptic temporal scrubbing.",
                remoteExcerpt: "Bioluminescent OLED Void canvas (#000000) keeps focus on glassmorphism spheres, Bezier edges, and 120Hz spatial pinch radial menus."
            )
        ]
    }
}

private struct PersistedGraph: Codable {
    let nodes: [ThoughtNode]
    let edges: [ThoughtEdge]
    let branches: [GraphBranch]
}
