import Foundation

/// Hybrid Vector Cosine (0.70) + BM25 Lexical (0.30) search engine matching `core/src/graph/mod.rs`.
public struct HybridSearchEngine: Sendable {
    private let embedder = LocalEmbedder()

    public init() {}

    public func search(
        query: String,
        in nodes: [ThoughtNode],
        allowedKinds: Set<NodeKind> = Set(NodeKind.allCases),
        cutoffDate: Date? = nil,
        limit: Int = 20
    ) -> [SearchResult] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let filteredNodes = nodes.filter { node in
            allowedKinds.contains(node.kind) &&
            (cutoffDate.map { node.createdAt <= $0 } ?? true)
        }

        guard !trimmed.isEmpty else {
            return filteredNodes
                .sorted { $0.updatedAt > $1.updatedAt }
                .prefix(limit)
                .map { SearchResult(node: $0, score: 1.0, vectorSimilarity: 1.0, bm25Score: 1.0) }
        }

        let queryEmbedding = embedder.embed(trimmed)
        let queryTerms = tokenize(trimmed)
        let avgDocLen = max(
            1.0,
            Double(filteredNodes.reduce(0) { $0 + tokenize($1.title + " " + $1.content).count }) /
                Double(max(filteredNodes.count, 1))
        )

        // Document frequencies for IDF
        var docFreq: [String: Int] = [:]
        for term in Set(queryTerms) {
            docFreq[term] = filteredNodes.filter {
                let tokens = Set(tokenize($0.title + " " + $0.content + " " + $0.metadata.tags.joined(separator: " ")))
                return tokens.contains(term)
            }.count
        }

        let rawScored: [(ThoughtNode, Float, Float)] = filteredNodes.map { node in
            let nodeEmbedding = node.embedding.isEmpty ? embedder.embed(node.title + " " + node.content) : node.embedding
            let vecSim = max(0, LocalEmbedder.cosineSimilarity(queryEmbedding, nodeEmbedding))
            let bm25 = computeBM25(
                queryTerms: queryTerms,
                node: node,
                totalDocs: filteredNodes.count,
                avgDocLen: avgDocLen,
                docFreq: docFreq
            )
            return (node, vecSim, bm25)
        }

        let maxBM25 = max(rawScored.map(\.2).max() ?? 1.0, 0.0001)

        return rawScored
            .map { node, vecSim, bm25 in
                let normBM25 = bm25 / maxBM25
                let hybrid = (0.70 * vecSim) + (0.30 * normBM25)
                return SearchResult(
                    node: node,
                    score: hybrid,
                    vectorSimilarity: vecSim,
                    bm25Score: normBM25
                )
            }
            .filter { $0.score > 0.04 }
            .sorted { $0.score > $1.score }
            .prefix(limit)
            .map { $0 }
    }

    private func computeBM25(
        queryTerms: [String],
        node: ThoughtNode,
        totalDocs: Int,
        avgDocLen: Double,
        docFreq: [String: Int]
    ) -> Float {
        let titleTokens = tokenize(node.title)
        let bodyTokens = tokenize(node.content + " " + node.metadata.tags.joined(separator: " "))
        let allTokens = titleTokens + titleTokens + bodyTokens // 2x boost for title hits
        let docLen = Double(max(allTokens.count, 1))

        var tfMap: [String: Int] = [:]
        for token in allTokens {
            tfMap[token, default: 0] += 1
        }

        let k1 = 1.5
        let b = 0.75
        var score = 0.0

        for term in queryTerms {
            let tf = Double(tfMap[term] ?? 0)
            guard tf > 0 else { continue }
            let df = Double(docFreq[term] ?? 0)
            let idf = log(1.0 + (Double(totalDocs) - df + 0.5) / (df + 0.5))
            let numerator = tf * (k1 + 1.0)
            let denominator = tf + k1 * (1.0 - b + b * (docLen / avgDocLen))
            score += idf * (numerator / denominator)
        }

        return Float(score)
    }

    private func tokenize(_ text: String) -> [String] {
        text.lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { $0.count >= 2 }
    }
}
