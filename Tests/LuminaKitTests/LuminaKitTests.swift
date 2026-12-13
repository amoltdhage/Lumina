import Foundation
import Testing
@testable import LuminaKit

@Suite("LuminaKit Core Engine Tests")
struct LuminaKitTests {
    @Test("Embeddings are 384-dim L2 normalized and cluster related concepts")
    func testEmbeddingNormalizationAndSimilarity() {
        let embedder = LocalEmbedder()
        let swiftVec = embedder.embed("Swift 6 actor isolation MainActor Sendable concurrency")
        let rustVec = embedder.embed("Rust Send Sync thread safety concurrency")
        let cookingVec = embedder.embed("Sourdough bread baking fermentation starter flour")

        #expect(swiftVec.count == 384)
        let norm = sqrt(swiftVec.reduce(0) { $0 + $1 * $1 })
        #expect(abs(norm - 1.0) < 0.001)

        let relatedSim = LocalEmbedder.cosineSimilarity(swiftVec, rustVec)
        let unrelatedSim = LocalEmbedder.cosineSimilarity(swiftVec, cookingVec)
        #expect(relatedSim > unrelatedSim)
    }

    @Test("Hybrid search ranks Swift + Rust concurrency nodes at top")
    @MainActor
    func testHybridSearch() {
        let store = LuminaStore(storageURL: nil, seedDemoIfEmpty: true)
        let results = store.search("Swift actor isolation vs Rust Sendable")

        #expect(!results.isEmpty)
        let topIds = Set(results.prefix(3).map(\.node.id))
        #expect(topIds.contains("n-concurrency-comp") || topIds.contains("n-swift-concurrency") || topIds.contains("n-rust-sendable"))
    }

    @Test("Force-directed layout separates nodes without NaN")
    @MainActor
    func testForceLayoutRelaxation() {
        let store = LuminaStore(storageURL: nil, seedDemoIfEmpty: true)
        let positions = store.computeInitialLayout()

        #expect(positions.count == store.nodes.count)
        for pos in positions {
            #expect(!pos.position.x.isNaN)
            #expect(!pos.position.y.isNaN)
            #expect(!pos.position.z.isNaN)
        }
    }

    @Test("Local RAG engine synthesizes answer with verifiable citations")
    @MainActor
    func testLocalRAGCitations() {
        let store = LuminaStore(storageURL: nil, seedDemoIfEmpty: true)
        let response = store.ask(
            "How does my Swift actor isolation pattern compare to the Rust Sendable approach?",
            model: .gemma2B
        )

        #expect(!response.answer.isEmpty)
        #expect(!response.citations.isEmpty)
        #expect(response.confidence > 0.5)
    }

    @Test("Ingest creates node and links semantic neighbors")
    @MainActor
    func testIngestAndSemanticLinking() {
        let store = LuminaStore(storageURL: nil, seedDemoIfEmpty: true)
        let initialCount = store.nodes.count
        let initialEdges = store.edges.count

        let created = store.ingest(
            kind: .note,
            title: "Metal Shader Concurrency Notes",
            content: "Compute kernels in Metal synchronize threadgroups while Swift actors isolate host state.",
            metadata: NodeMetadata(tags: ["metal", "swift", "gpu"])
        )

        #expect(store.nodes.count == initialCount + 1)
        #expect(store.edges.count > initialEdges)
        #expect(store.neighbors(of: created.id).isEmpty == false)
    }

    @Test("CRDT conflict resolution merges and clears conflict")
    @MainActor
    func testCRDTConflictResolution() {
        let store = LuminaStore(storageURL: nil, seedDemoIfEmpty: true)
        #expect(!store.conflicts.isEmpty)
        let conflict = store.conflicts[0]

        store.resolveConflict(conflict, strategy: .autoCRDT)

        #expect(store.conflicts.isEmpty)
        #expect(store.syncStatus().conflictCount == 0)
    }

    @Test("Temporal activity filters past vs ghost future nodes and supports branching")
    @MainActor
    func testTemporalTimelineAndBranching() {
        let store = LuminaStore(storageURL: nil, seedDemoIfEmpty: true)
        let pastDate = Date().addingTimeInterval(-86400 * 30)
        let activity = store.timelineActivity(at: pastDate)

        #expect(activity.visibleNodes > 0)
        #expect(activity.ghostNodes > 0)

        let branch = store.createBranch(name: "experiment-crdt", at: pastDate)
        #expect(store.activeBranchId == branch.id)
        #expect(store.branches.contains { $0.id == branch.id })
    }

    @Test("SQLite3 store persists nodes, edges, FTS5 search, and CRUD updates")
    @MainActor
    func testSQLitePersistenceAndCRUD() throws {
        let dbURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("lumina_test_\(UUID().uuidString).sqlite")
        defer { try? FileManager.default.removeItem(at: dbURL) }

        let store = LuminaStore(storageURL: dbURL, seedDemoIfEmpty: true)
        let created = store.ingest(
            kind: .note,
            title: "SQLite FTS5 Persistence Check",
            content: "On-device SQLite WAL mode stores 384-dim vectors and FTS5 tokens.",
            metadata: NodeMetadata(tags: ["sqlite", "wal"])
        )
        store.updateNode(
            id: created.id,
            title: "SQLite FTS5 Updated",
            content: "Updated WAL persistence verified across reload.",
            tags: ["sqlite", "updated"]
        )

        let reloaded = LuminaStore(storageURL: dbURL, seedDemoIfEmpty: false)
        let found = reloaded.nodes.first { $0.id == created.id }
        #expect(found?.title == "SQLite FTS5 Updated")
        #expect(found?.version == 2)

        let sqlite = try SQLiteGraphStore(databaseURL: dbURL)
        let ftsHits = sqlite.ftsSearchNodeIds(matching: "WAL persistence")
        #expect(ftsHits.contains(created.id))

        reloaded.deleteNode(id: created.id)
        let afterDelete = LuminaStore(storageURL: dbURL, seedDemoIfEmpty: false)
        #expect(afterDelete.nodes.contains { $0.id == created.id } == false)
    }

    @Test("VectorClock CRDT delta merges remote nodes deterministically")
    @MainActor
    func testVectorClockDeltaMerge() {
        let local = LuminaStore(storageURL: nil, seedDemoIfEmpty: true)
        let remote = LuminaStore(storageURL: nil, seedDemoIfEmpty: false)
        let remoteNode = remote.ingest(
            kind: .concept,
            title: "Remote Vision Pro Note",
            content: "Spatial gesture delta from Apple Vision Pro.",
            metadata: NodeMetadata(tags: ["visionos"])
        )

        let delta = remote.exportCRDTDelta()
        local.mergeCRDTDelta(delta)

        #expect(local.nodes.contains { $0.id == remoteNode.id })
        #expect(local.vectorClock.totalOperations > 1)
    }
}
