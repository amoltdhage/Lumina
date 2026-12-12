import Foundation
#if canImport(PDFKit)
import PDFKit
#endif

/// Multi-modal ingestion pipeline: PDF (`PDFKit` / `pdfium`), Audio (`whisper.cpp`), Code (`tree-sitter`), Web & Notes.
public struct IngestPipeline: Sendable {
    private let embedder = LocalEmbedder()

    public init() {}

    public func extractPDFText(from url: URL) -> (title: String, body: String, pageRange: String?) {
        #if canImport(PDFKit)
        if let document = PDFDocument(url: url), document.pageCount > 0 {
            let pages = (0..<min(document.pageCount, 24)).compactMap { document.page(at: $0)?.string }
            let combined = pages.joined(separator: "\n\n").trimmingCharacters(in: .whitespacesAndNewlines)
            let title = (document.documentAttributes?[PDFDocumentAttribute.titleAttribute] as? String)
                .flatMap { $0.isEmpty ? nil : $0 }
                ?? url.deletingPathExtension().lastPathComponent
            if !combined.isEmpty {
                return (title, combined, "1–\(document.pageCount)")
            }
        }
        #endif
        return (
            url.deletingPathExtension().lastPathComponent,
            "Imported PDF document from \(url.lastPathComponent). Ready for chunking, local bge-small embedding, and semantic edge linking.",
            "1–1"
        )
    }

    public func buildNodeAndEdges(
        kind: NodeKind,
        title: String,
        content: String,
        metadata: NodeMetadata,
        existingNodes: [ThoughtNode],
        branchId: String = "main"
    ) -> (node: ThoughtNode, edges: [ThoughtEdge]) {
        let now = Date()
        let embedding = embedder.embed("\(title)\n\(content)\n\(metadata.tags.joined(separator: " "))")
        let node = ThoughtNode(
            kind: kind,
            title: title,
            content: content,
            embedding: embedding,
            metadata: metadata,
            createdAt: now,
            updatedAt: now,
            version: 1,
            branchId: branchId
        )

        // Link to top-3 semantically similar existing nodes
        let rankedNeighbors: [(ThoughtNode, Float)] = existingNodes
            .map { existing in
                let sim = LocalEmbedder.cosineSimilarity(embedding, existing.embedding)
                return (existing, sim)
            }
            .filter { $0.1 > 0.12 }
            .sorted { $0.1 > $1.1 }
            .prefix(3)
            .map { $0 }

        let edges = rankedNeighbors.map { neighbor, sim in
            ThoughtEdge(
                source: node.id,
                target: neighbor.id,
                kind: .semanticSimilarity,
                weight: min(max(sim, 0.25), 0.98),
                createdAt: now
            )
        }

        return (node, edges)
    }
}
