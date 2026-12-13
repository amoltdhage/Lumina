import Foundation
import LuminaKit
import Network

@MainActor
final class PeerConnectionManager: ObservableObject {
    @Published var isContinuousSync = true
    @Published var isBonjourActive = false
    @Published var discoveredLanServices: [String] = []
    @Published var encryptionKeyFingerprint = "ED25519 · 8F3A:92C1:44E0:B71D"
    @Published var relayEndpoint = "wss://relay.lumina.local/crdt"
    @Published var showConflictPreview: SyncConflict?
    @Published var showKeysSheet = false

    private var browser: NWBrowser?

    func toggleBonjourDiscovery() {
        if isBonjourActive {
            browser?.cancel()
            browser = nil
            isBonjourActive = false
            return
        }

        let descriptor = NWBrowser.Descriptor.bonjour(type: "_lumina._tcp", domain: "local.")
        let params = NWParameters.tcp
        let nwBrowser = NWBrowser(for: descriptor, using: params)
        nwBrowser.browseResultsChangedHandler = { [weak self] results, _ in
            let names = results.compactMap { result -> String? in
                if case .service(let name, _, _, _) = result.endpoint {
                    return name
                }
                return nil
            }
            Task { @MainActor in
                self?.discoveredLanServices = names
            }
        }
        nwBrowser.start(queue: .main)
        self.browser = nwBrowser
        isBonjourActive = true
    }
}
