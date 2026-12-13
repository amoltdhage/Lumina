import Accelerate
import Foundation
#if canImport(NaturalLanguage)
import NaturalLanguage
#endif

/// On-device 384-dimensional normalized vector embedder (`bge-small-en-v1.5` compatible layout).
/// Uses semantic concept projection + hashed n-gram features so related concepts cluster naturally
/// even before loading external ONNX/CoreML model weights.
public struct LocalEmbedder: Sendable {
    public static let dimension = 384

    public init() {}

    public func embed(_ text: String) -> [Float] {
        var vector = [Float](repeating: 0, count: Self.dimension)
        let normalized = text
            .lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { $0.count >= 2 }

        guard !normalized.isEmpty else {
            return vector
        }

        for (index, token) in normalized.enumerated() {
            let weight = 1.0 / sqrt(Float(index + 1))
            project(token: token, weight: weight, into: &vector)

            // Inject semantic concept bridges across domains (Swift, Rust, Metal, CRDT, Spatial)
            for concept in Self.semanticNeighbors(for: token) {
                project(token: concept, weight: weight * 0.65, into: &vector)
            }
        }

        // Character bigram signals for morphological similarity (e.g. concurrency / concurrent)
        for token in normalized where token.count >= 4 {
            let chars = Array(token)
            for i in 0..<(chars.count - 2) {
                let trigram = String(chars[i...(i + 2)])
                project(token: trigram, weight: 0.35, into: &vector)
            }
        }

        return Self.l2Normalize(vector)
    }

    public static func cosineSimilarity(_ a: [Float], _ b: [Float]) -> Float {
        guard a.count == b.count, !a.isEmpty else { return 0 }
        var dot: Float = 0
        var magA: Float = 0
        var magB: Float = 0
        vDSP_dotpr(a, 1, b, 1, &dot, vDSP_Length(a.count))
        vDSP_svesq(a, 1, &magA, vDSP_Length(a.count))
        vDSP_svesq(b, 1, &magB, vDSP_Length(b.count))
        let denom = sqrt(magA) * sqrt(magB)
        guard denom > 0 else { return 0 }
        return min(max(dot / denom, -1), 1)
    }

    private func project(token: String, weight: Float, into vector: inout [Float]) {
        let h1 = Self.fnv1a(token)
        let h2 = Self.fnv1a("salt:\(token)")
        let idx1 = Int(h1 % UInt64(Self.dimension))
        let idx2 = Int(h2 % UInt64(Self.dimension))
        let sign1: Float = ((h1 >> 31) & 1) == 0 ? 1 : -1
        let sign2: Float = ((h2 >> 31) & 1) == 0 ? 1 : -1
        vector[idx1] += sign1 * weight
        vector[idx2] += sign2 * (weight * 0.7)
    }

    private static func l2Normalize(_ vector: [Float]) -> [Float] {
        let norm = sqrt(vector.reduce(0) { $0 + $1 * $1 })
        guard norm > 0 else { return vector }
        return vector.map { $0 / norm }
    }

    private static func fnv1a(_ text: String) -> UInt64 {
        var hash: UInt64 = 0xcbf29ce484222325
        for byte in text.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 0x100000001b3
        }
        return hash
    }

    private static func semanticNeighbors(for token: String) -> [String] {
        switch token {
        case "swift", "actor", "mainactor", "sendable", "async", "await", "concurrency":
            return ["isolation", "concurrency", "thread", "safety"]
        case "rust", "send", "sync", "cargo", "uniffi", "ffi":
            return ["ownership", "thread", "safety", "concurrency"]
        case "metal", "shader", "gpu", "scenekit", "realitykit", "visionos", "spatial":
            return ["rendering", "3d", "layout", "physics"]
        case "automerge", "crdt", "yjs", "webrtc", "peer", "replication":
            return ["distributed", "merge", "conflict", "sync"]
        case "rag", "llm", "llama", "gemma", "phi", "embedding", "sqlite", "vec":
            return ["retrieval", "vector", "citation", "semantic"]
        default:
            return []
        }
    }
}
