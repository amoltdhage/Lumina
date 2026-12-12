import Foundation
import LuminaKit
import simd

@MainActor
final class LayoutEngine {
    private let metalCompute = MetalCompute()
    private let cpuEngine = ForceLayoutEngine()

    var usesMetal: Bool { metalCompute.isMetalAvailable }

    func initialPositions(for nodes: [ThoughtNode]) -> [LayoutPos] {
        cpuEngine.initialPositions(for: nodes, radius: 2.5)
    }

    func step(positions: inout [LayoutPos], edges: [ThoughtEdge]) {
        metalCompute.stepLayout(positions: &positions, edges: edges)
    }

    func relax(nodes: [ThoughtNode], edges: [ThoughtEdge], iterations: Int = 60) -> [LayoutPos] {
        var positions = initialPositions(for: nodes)
        for _ in 0..<iterations {
            step(positions: &positions, edges: edges)
        }
        return positions
    }
}
