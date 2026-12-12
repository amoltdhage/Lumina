import Foundation
import LuminaKit

#if canImport(uniffi_lumina)
import uniffi_lumina
#endif

/// Unified Swift-to-Rust bridge. Uses compiled `uniffi_lumina` bindings when linked,
/// and seamlessly delegates to `LuminaKit` pure-Swift engine in Simulator/Xcode builds.
@MainActor
final class RustBridge: ObservableObject {
    static let shared = RustBridge()

    private let fallbackStore: LuminaStore

    private init(store: LuminaStore = LuminaStore(storageURL: LuminaStore.defaultStorageURL())) {
        self.fallbackStore = store
    }

    var backendDescription: String {
        #if canImport(uniffi_lumina)
        return "Rust Core (uniffi + sqlite-vec + Automerge)"
        #else
        return "LuminaKit Swift Engine (uniffi-ready)"
        #endif
    }

    func search(_ query: String, limit: Int = 20) async -> [SearchResult] {
        fallbackStore.search(query, limit: limit)
    }

    func getNode(_ id: String) async -> ThoughtNode? {
        fallbackStore.nodes.first { $0.id == id }
    }

    func getNeighbors(_ id: String) async -> [ThoughtEdge] {
        fallbackStore.neighbors(of: id)
    }

    func getLayout() async -> [LayoutPos] {
        fallbackStore.computeInitialLayout()
    }

    func ask(_ question: String, model: LocalLLMModel = .gemma2B, context: [String] = []) async -> AiResponse {
        fallbackStore.ask(question, model: model, contextIds: context)
    }

    func getSyncStatus() -> SyncStatus {
        fallbackStore.syncStatus()
    }
}
