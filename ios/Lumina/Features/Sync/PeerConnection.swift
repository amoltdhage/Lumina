import Foundation
import LuminaKit

@MainActor
final class PeerConnectionManager: ObservableObject {
    @Published var isContinuousSync = true
    @Published var encryptionKeyFingerprint = "ED25519 · 8F3A:92C1:44E0:B71D"
    @Published var relayEndpoint = "wss://relay.lumina.local/crdt"
    @Published var showConflictPreview: SyncConflict?
    @Published var showKeysSheet = false
}
