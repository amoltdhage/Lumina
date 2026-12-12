import LuminaKit
import SwiftUI

enum LuminaTab: String, CaseIterable, Identifiable {
    case nexus = "Nexus"
    case chat = "Synapse"
    case capture = "Capture"
    case temporal = "Temporal"
    case sync = "Sync"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .nexus: return "point.3.connected.trianglepath.dotted"
        case .chat: return "sparkles"
        case .capture: return "plus.circle.fill"
        case .temporal: return "clock.arrow.circlepath"
        case .sync: return "network"
        }
    }
}

@MainActor
final class AppState: ObservableObject {
    @Published var store: LuminaStore
    @Published var selectedTab: LuminaTab = .nexus
    @Published var appearance: LuminaAppearance = .voidDark
    @Published var selectedModel: LocalLLMModel = .gemma2B
    @Published var focusedNode: ThoughtNode?
    @Published var pendingChatPrompt: String?
    @Published var showSearchSheet = false
    @Published var showSettingsSheet = false

    init(store: LuminaStore = LuminaStore(storageURL: LuminaStore.defaultStorageURL())) {
        self.store = store
    }

    func focusInGraph(_ node: ThoughtNode) {
        focusedNode = node
        selectedTab = .nexus
    }

    func askAboutNode(_ node: ThoughtNode) {
        pendingChatPrompt = "Explain the key insights from \"\(node.title)\" and how it connects to my other notes."
        selectedTab = .chat
    }
}
