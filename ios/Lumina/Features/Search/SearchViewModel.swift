import Foundation
import LuminaKit

@MainActor
final class SearchViewModel: ObservableObject {
    @Published var query: String = ""
    @Published var selectedKind: NodeKind? = nil
    @Published var results: [SearchResult] = []

    func runSearch(in store: LuminaStore) {
        let allowed = selectedKind.map { Set([$0]) } ?? Set(NodeKind.allCases)
        results = store.search(query, kinds: allowed, limit: 25)
    }
}
