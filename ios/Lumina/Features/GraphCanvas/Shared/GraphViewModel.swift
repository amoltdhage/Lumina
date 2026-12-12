import Combine
import Foundation
import LuminaKit
import SwiftUI

@MainActor
final class GraphViewModel: ObservableObject {
    @Published var positions: [String: SIMD3<Float>] = [:]
    @Published var layoutPositions: [LayoutPos] = []
    @Published var activeKinds: Set<NodeKind> = Set(NodeKind.allCases)
    @Published var showFilterSheet = false
    @Published var showLinkPicker = false
    @Published var linkSourceNode: ThoughtNode?
    @Published var isPhysicsRunning = true
    @Published var frameCounter = 0

    let layoutEngine = LayoutEngine()
    private var syncedNodeIds: Set<String> = []

    func syncNodes(_ nodes: [ThoughtNode], edges: [ThoughtEdge]) {
        let filteredNodes = nodes.filter { activeKinds.contains($0.kind) }
        let currentIds = Set(filteredNodes.map(\.id))

        if currentIds != syncedNodeIds || layoutPositions.isEmpty {
            syncedNodeIds = currentIds
            layoutPositions = layoutEngine.relax(nodes: filteredNodes, edges: edges, iterations: 45)
            rebuildPositionLookup()
        }
    }

    func stepPhysics(edges: [ThoughtEdge]) {
        guard isPhysicsRunning, layoutPositions.count > 1 else { return }
        layoutEngine.step(positions: &layoutPositions, edges: edges)
        rebuildPositionLookup()
        frameCounter += 1
    }

    func relayout(nodes: [ThoughtNode], edges: [ThoughtEdge]) {
        let filteredNodes = nodes.filter { activeKinds.contains($0.kind) }
        layoutPositions = layoutEngine.relax(nodes: filteredNodes, edges: edges, iterations: 75)
        rebuildPositionLookup()
    }

    func toggleKind(_ kind: NodeKind) {
        if activeKinds.contains(kind) {
            if activeKinds.count > 1 {
                activeKinds.remove(kind)
            }
        } else {
            activeKinds.insert(kind)
        }
    }

    private func rebuildPositionLookup() {
        var dict: [String: SIMD3<Float>] = [:]
        dict.reserveCapacity(layoutPositions.count)
        for item in layoutPositions {
            dict[item.nodeId] = item.position
        }
        positions = dict
    }
}
