import XCTest
@testable import LuminaKit

final class LuminaAppSmokeTests: XCTestCase {
    @MainActor
    func testSeededBrainProvidesSearchAndRAG() {
        let store = LuminaStore(storageURL: nil, seedDemoIfEmpty: true)
        XCTAssertFalse(store.nodes.isEmpty)
        XCTAssertFalse(store.edges.isEmpty)

        let hits = store.search("Swift Concurrency")
        XCTAssertFalse(hits.isEmpty)

        let answer = store.ask("Compare Swift actor and Rust Sendable", model: .gemma2B)
        XCTAssertFalse(answer.citations.isEmpty)
    }
}
