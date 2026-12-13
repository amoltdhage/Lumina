import Foundation
import SQLite3

private let sqliteTransient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

/// Real on-device SQLite + FTS5 persistence engine for LuminaKit.
/// Mirrors `core/src/graph/schema.sql` (`nodes`, `edges`, `nodes_fts`, `graph_branches`).
public final class SQLiteGraphStore {
    private var db: OpaquePointer?

    public init(databaseURL: URL) throws {
        let dir = databaseURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        var handle: OpaquePointer?
        let flags = SQLITE_OPEN_CREATE | SQLITE_OPEN_READWRITE | SQLITE_OPEN_FULLMUTEX
        guard sqlite3_open_v2(databaseURL.path, &handle, flags, nil) == SQLITE_OK, let handle else {
            let message = handle.flatMap { String(cString: sqlite3_errmsg($0)) } ?? "Unable to open SQLite database"
            if let handle { sqlite3_close(handle) }
            throw SQLiteStoreError.openFailed(message)
        }
        self.db = handle
        try executeSchema()
    }

    deinit {
        if let db {
            sqlite3_close(db)
        }
    }

    public func upsertNode(_ node: ThoughtNode) throws {
        guard let db else { return }
        let sql = """
        INSERT INTO nodes (id, kind, title, content, embedding, metadata_json, created_at, updated_at, version, branch_id)
        VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8, ?9, ?10)
        ON CONFLICT(id) DO UPDATE SET
            kind = excluded.kind,
            title = excluded.title,
            content = excluded.content,
            embedding = excluded.embedding,
            metadata_json = excluded.metadata_json,
            updated_at = excluded.updated_at,
            version = excluded.version,
            branch_id = excluded.branch_id;
        """
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw SQLiteStoreError.prepareFailed(lastErrorMessage())
        }
        defer { sqlite3_finalize(stmt) }

        let metadataData = (try? JSONEncoder().encode(node.metadata)) ?? Data("{}".utf8)
        let metadataJSON = String(data: metadataData, encoding: .utf8) ?? "{}"
        let embeddingData = node.embedding.withUnsafeBufferPointer { buffer in
            Data(buffer: buffer)
        }

        sqlite3_bind_text(stmt, 1, node.id, -1, sqliteTransient)
        sqlite3_bind_text(stmt, 2, node.kind.rawValue, -1, sqliteTransient)
        sqlite3_bind_text(stmt, 3, node.title, -1, sqliteTransient)
        sqlite3_bind_text(stmt, 4, node.content, -1, sqliteTransient)
        embeddingData.withUnsafeBytes { raw in
            _ = sqlite3_bind_blob(stmt, 5, raw.baseAddress, Int32(embeddingData.count), sqliteTransient)
        }
        sqlite3_bind_text(stmt, 6, metadataJSON, -1, sqliteTransient)
        sqlite3_bind_int64(stmt, 7, Int64(node.createdAt.timeIntervalSince1970 * 1000.0))
        sqlite3_bind_int64(stmt, 8, Int64(node.updatedAt.timeIntervalSince1970 * 1000.0))
        sqlite3_bind_int64(stmt, 9, Int64(node.version))
        sqlite3_bind_text(stmt, 10, node.branchId, -1, sqliteTransient)

        guard sqlite3_step(stmt) == SQLITE_DONE else {
            throw SQLiteStoreError.stepFailed(lastErrorMessage())
        }

        // Keep FTS5 index synchronized
        try exec(sql: "DELETE FROM nodes_fts WHERE node_id = ?1;", bindText: [(1, node.id)])
        try exec(
            sql: "INSERT INTO nodes_fts (node_id, title, content) VALUES (?1, ?2, ?3);",
            bindText: [(1, node.id), (2, node.title), (3, node.content)]
        )
    }

    public func deleteNode(id: String) throws {
        try exec(sql: "DELETE FROM nodes_fts WHERE node_id = ?1;", bindText: [(1, id)])
        try exec(sql: "DELETE FROM nodes WHERE id = ?1;", bindText: [(1, id)])
    }

    public func upsertEdge(_ edge: ThoughtEdge) throws {
        guard let db else { return }
        let sql = """
        INSERT INTO edges (id, source_id, target_id, kind, weight, created_at)
        VALUES (?1, ?2, ?3, ?4, ?5, ?6)
        ON CONFLICT(id) DO UPDATE SET
            weight = excluded.weight,
            kind = excluded.kind;
        """
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw SQLiteStoreError.prepareFailed(lastErrorMessage())
        }
        defer { sqlite3_finalize(stmt) }

        sqlite3_bind_text(stmt, 1, edge.id, -1, sqliteTransient)
        sqlite3_bind_text(stmt, 2, edge.source, -1, sqliteTransient)
        sqlite3_bind_text(stmt, 3, edge.target, -1, sqliteTransient)
        sqlite3_bind_text(stmt, 4, edge.kind.rawValue, -1, sqliteTransient)
        sqlite3_bind_double(stmt, 5, Double(edge.weight))
        sqlite3_bind_int64(stmt, 6, Int64(edge.createdAt.timeIntervalSince1970 * 1000.0))

        guard sqlite3_step(stmt) == SQLITE_DONE else {
            throw SQLiteStoreError.stepFailed(lastErrorMessage())
        }
    }

    public func upsertBranch(_ branch: GraphBranch) throws {
        guard let db else { return }
        let sql = """
        INSERT INTO graph_branches (id, name, parent_branch_id, branched_at_ms, created_at)
        VALUES (?1, ?2, ?3, ?4, ?5)
        ON CONFLICT(id) DO UPDATE SET name = excluded.name;
        """
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw SQLiteStoreError.prepareFailed(lastErrorMessage())
        }
        defer { sqlite3_finalize(stmt) }

        sqlite3_bind_text(stmt, 1, branch.id, -1, sqliteTransient)
        sqlite3_bind_text(stmt, 2, branch.name, -1, sqliteTransient)
        if let parent = branch.parentBranchId {
            sqlite3_bind_text(stmt, 3, parent, -1, sqliteTransient)
        } else {
            sqlite3_bind_null(stmt, 3)
        }
        sqlite3_bind_int64(stmt, 4, Int64(branch.branchedAt.timeIntervalSince1970 * 1000.0))
        sqlite3_bind_int64(stmt, 5, Int64(branch.createdAt.timeIntervalSince1970 * 1000.0))

        guard sqlite3_step(stmt) == SQLITE_DONE else {
            throw SQLiteStoreError.stepFailed(lastErrorMessage())
        }
    }

    public func loadAll() throws -> (nodes: [ThoughtNode], edges: [ThoughtEdge], branches: [GraphBranch]) {
        guard let db else { return ([], [], []) }

        var nodes: [ThoughtNode] = []
        let nodeSQL = "SELECT id, kind, title, content, embedding, metadata_json, created_at, updated_at, version, branch_id FROM nodes ORDER BY updated_at DESC;"
        var nodeStmt: OpaquePointer?
        if sqlite3_prepare_v2(db, nodeSQL, -1, &nodeStmt, nil) == SQLITE_OK {
            defer { sqlite3_finalize(nodeStmt) }
            while sqlite3_step(nodeStmt) == SQLITE_ROW {
                let id = columnText(nodeStmt, 0)
                let kind = NodeKind(rawValue: columnText(nodeStmt, 1)) ?? .note
                let title = columnText(nodeStmt, 2)
                let content = columnText(nodeStmt, 3)
                let embedding = columnFloatVector(nodeStmt, 4)
                let metaJSON = columnText(nodeStmt, 5)
                let metadata = (try? JSONDecoder().decode(NodeMetadata.self, from: Data(metaJSON.utf8))) ?? NodeMetadata()
                let createdAt = Date(timeIntervalSince1970: Double(sqlite3_column_int64(nodeStmt, 6)) / 1000.0)
                let updatedAt = Date(timeIntervalSince1970: Double(sqlite3_column_int64(nodeStmt, 7)) / 1000.0)
                let version = UInt64(max(1, sqlite3_column_int64(nodeStmt, 8)))
                let branchId = columnText(nodeStmt, 9)

                nodes.append(
                    ThoughtNode(
                        id: id,
                        kind: kind,
                        title: title,
                        content: content,
                        embedding: embedding,
                        metadata: metadata,
                        createdAt: createdAt,
                        updatedAt: updatedAt,
                        version: version,
                        branchId: branchId.isEmpty ? "main" : branchId
                    )
                )
            }
        }

        var edges: [ThoughtEdge] = []
        let edgeSQL = "SELECT id, source_id, target_id, kind, weight, created_at FROM edges;"
        var edgeStmt: OpaquePointer?
        if sqlite3_prepare_v2(db, edgeSQL, -1, &edgeStmt, nil) == SQLITE_OK {
            defer { sqlite3_finalize(edgeStmt) }
            while sqlite3_step(edgeStmt) == SQLITE_ROW {
                let id = columnText(edgeStmt, 0)
                let source = columnText(edgeStmt, 1)
                let target = columnText(edgeStmt, 2)
                let kind = EdgeKind(rawValue: columnText(edgeStmt, 3)) ?? .semanticSimilarity
                let weight = Float(sqlite3_column_double(edgeStmt, 4))
                let createdAt = Date(timeIntervalSince1970: Double(sqlite3_column_int64(edgeStmt, 5)) / 1000.0)
                edges.append(ThoughtEdge(id: id, source: source, target: target, kind: kind, weight: weight, createdAt: createdAt))
            }
        }

        var branches: [GraphBranch] = []
        let branchSQL = "SELECT id, name, parent_branch_id, branched_at_ms, created_at FROM graph_branches;"
        var branchStmt: OpaquePointer?
        if sqlite3_prepare_v2(db, branchSQL, -1, &branchStmt, nil) == SQLITE_OK {
            defer { sqlite3_finalize(branchStmt) }
            while sqlite3_step(branchStmt) == SQLITE_ROW {
                let id = columnText(branchStmt, 0)
                let name = columnText(branchStmt, 1)
                let parent = sqlite3_column_type(branchStmt, 2) == SQLITE_NULL ? nil : columnText(branchStmt, 2)
                let branchedAt = Date(timeIntervalSince1970: Double(sqlite3_column_int64(branchStmt, 3)) / 1000.0)
                let createdAt = Date(timeIntervalSince1970: Double(sqlite3_column_int64(branchStmt, 4)) / 1000.0)
                branches.append(GraphBranch(id: id, name: name, parentBranchId: parent, branchedAt: branchedAt, createdAt: createdAt))
            }
        }

        return (nodes, edges, branches)
    }

    public func ftsSearchNodeIds(matching query: String, limit: Int = 20) -> [String] {
        guard let db else { return [] }
        let sanitized = query
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
            .map { "\($0)*" }
            .joined(separator: " OR ")
        guard !sanitized.isEmpty else { return [] }

        let sql = "SELECT node_id FROM nodes_fts WHERE nodes_fts MATCH ?1 ORDER BY bm25(nodes_fts) LIMIT ?2;"
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return [] }
        defer { sqlite3_finalize(stmt) }

        sqlite3_bind_text(stmt, 1, sanitized, -1, sqliteTransient)
        sqlite3_bind_int(stmt, 2, Int32(limit))

        var ids: [String] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            ids.append(columnText(stmt, 0))
        }
        return ids
    }

    public func clearAll() throws {
        try exec(sql: "DELETE FROM edges;")
        try exec(sql: "DELETE FROM nodes_fts;")
        try exec(sql: "DELETE FROM nodes;")
        try exec(sql: "DELETE FROM graph_branches;")
    }

    private func executeSchema() throws {
        let schema = """
        PRAGMA journal_mode = WAL;
        PRAGMA foreign_keys = ON;
        CREATE TABLE IF NOT EXISTS nodes (
            id TEXT PRIMARY KEY,
            kind TEXT NOT NULL,
            title TEXT NOT NULL,
            content TEXT NOT NULL,
            embedding BLOB NOT NULL,
            metadata_json TEXT NOT NULL DEFAULT '{}',
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL,
            version INTEGER NOT NULL DEFAULT 1,
            branch_id TEXT NOT NULL DEFAULT 'main'
        );
        CREATE TABLE IF NOT EXISTS edges (
            id TEXT PRIMARY KEY,
            source_id TEXT NOT NULL,
            target_id TEXT NOT NULL,
            kind TEXT NOT NULL,
            weight REAL NOT NULL,
            created_at INTEGER NOT NULL,
            FOREIGN KEY (source_id) REFERENCES nodes(id) ON DELETE CASCADE,
            FOREIGN KEY (target_id) REFERENCES nodes(id) ON DELETE CASCADE
        );
        CREATE INDEX IF NOT EXISTS idx_edges_source ON edges(source_id);
        CREATE INDEX IF NOT EXISTS idx_edges_target ON edges(target_id);
        CREATE VIRTUAL TABLE IF NOT EXISTS nodes_fts USING fts5(
            node_id UNINDEXED,
            title,
            content,
            tokenize = 'porter unicode61'
        );
        CREATE TABLE IF NOT EXISTS graph_branches (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            parent_branch_id TEXT,
            branched_at_ms INTEGER NOT NULL,
            created_at INTEGER NOT NULL
        );
        """
        guard let db else { return }
        var errMsg: UnsafeMutablePointer<CChar>?
        if sqlite3_exec(db, schema, nil, nil, &errMsg) != SQLITE_OK {
            let msg = errMsg.map { String(cString: $0) } ?? lastErrorMessage()
            if let errMsg { sqlite3_free(errMsg) }
            throw SQLiteStoreError.schemaFailed(msg)
        }
    }

    private func exec(sql: String, bindText: [(Int32, String)] = []) throws {
        guard let db else { return }
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw SQLiteStoreError.prepareFailed(lastErrorMessage())
        }
        defer { sqlite3_finalize(stmt) }
        for (idx, val) in bindText {
            sqlite3_bind_text(stmt, idx, val, -1, sqliteTransient)
        }
        guard sqlite3_step(stmt) == SQLITE_DONE else {
            throw SQLiteStoreError.stepFailed(lastErrorMessage())
        }
    }

    private func columnText(_ stmt: OpaquePointer?, _ index: Int32) -> String {
        guard let ptr = sqlite3_column_text(stmt, index) else { return "" }
        return String(cString: ptr)
    }

    private func columnFloatVector(_ stmt: OpaquePointer?, _ index: Int32) -> [Float] {
        guard let bytes = sqlite3_column_blob(stmt, index) else { return [] }
        let byteCount = Int(sqlite3_column_bytes(stmt, index))
        let floatCount = byteCount / MemoryLayout<Float>.stride
        guard floatCount > 0 else { return [] }
        let pointer = bytes.assumingMemoryBound(to: Float.self)
        return Array(UnsafeBufferPointer(start: pointer, count: floatCount))
    }

    private func lastErrorMessage() -> String {
        guard let db, let cStr = sqlite3_errmsg(db) else { return "Unknown SQLite error" }
        return String(cString: cStr)
    }
}

public enum SQLiteStoreError: Error, Sendable {
    case openFailed(String)
    case schemaFailed(String)
    case prepareFailed(String)
    case stepFailed(String)
}
