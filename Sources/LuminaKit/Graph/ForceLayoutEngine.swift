import Foundation
import simd

/// 3D Force-Directed Physics Engine (CPU reference matching `GraphLayout.metal`).
/// Used on macOS/tests and as a graceful fallback whenever Metal compute queue is unavailable.
public struct ForceLayoutEngine: Sendable {
    public struct PhysicsConfig: Sendable {
        public var deltaTime: Float = 0.016
        public var repulsionStrength: Float = 1.65
        public var attractionStrength: Float = 0.55
        public var damping: Float = 0.86
        public var centerGravity: Float = 0.14
        public var restLength: Float = 1.6

        public init() {}
    }

    public init() {}

    public func initialPositions(for nodes: [ThoughtNode], radius: Float = 2.6) -> [LayoutPos] {
        let count = max(nodes.count, 1)
        return nodes.enumerated().map { idx, node in
            // Fibonacci sphere distribution for balanced initial 3D spatial spread
            let i = Float(idx) + 0.5
            let n = Float(count)
            let phi = acos(1 - 2 * i / n)
            let theta = Float.pi * (1 + sqrt(5)) * i
            let r = radius * (0.75 + 0.25 * Float(idx % 3) / 2.0)
            let pos = SIMD3<Float>(
                r * sin(phi) * cos(theta),
                r * cos(phi) * 0.72,
                r * sin(phi) * sin(theta)
            )
            let mass: Float = node.kind == .synthesis || node.kind == .concept ? 1.35 : 1.0
            return LayoutPos(nodeId: node.id, position: pos, velocity: .zero, mass: mass)
        }
    }

    public func step(
        positions: inout [LayoutPos],
        edges: [ThoughtEdge],
        config: PhysicsConfig = PhysicsConfig()
    ) {
        let count = positions.count
        guard count > 1 else { return }

        var idToIndex: [String: Int] = [:]
        idToIndex.reserveCapacity(count)
        for (i, pos) in positions.enumerated() {
            idToIndex[pos.nodeId] = i
        }

        var forces = [SIMD3<Float>](repeating: .zero, count: count)

        // Pairwise repulsion
        for i in 0..<count {
            for j in (i + 1)..<count {
                let delta = positions[i].position - positions[j].position
                let distSq = max(simd_length_squared(delta), 0.0025)
                let dist = sqrt(distSq)
                let dir = delta / dist
                let mag = (config.repulsionStrength * positions[i].mass * positions[j].mass) / distSq
                let f = dir * mag
                forces[i] += f
                forces[j] -= f
            }
        }

        // Spring attraction along semantic/explicit edges
        for edge in edges {
            guard let sIdx = idToIndex[edge.source], let tIdx = idToIndex[edge.target] else { continue }
            let delta = positions[tIdx].position - positions[sIdx].position
            let dist = max(simd_length(delta), 0.001)
            let dir = delta / dist
            let displacement = dist - (config.restLength * (1.25 - 0.5 * edge.weight))
            let f = dir * (config.attractionStrength * max(edge.weight, 0.2) * displacement)
            forces[sIdx] += f
            forces[tIdx] -= f
        }

        // Center gravity + integration
        for i in 0..<count {
            forces[i] -= positions[i].position * config.centerGravity
            positions[i].velocity = (positions[i].velocity + forces[i] * config.deltaTime) * config.damping
            positions[i].position += positions[i].velocity * config.deltaTime
        }
    }

    public func relax(
        nodes: [ThoughtNode],
        edges: [ThoughtEdge],
        iterations: Int = 90
    ) -> [LayoutPos] {
        var positions = initialPositions(for: nodes)
        for _ in 0..<iterations {
            step(positions: &positions, edges: edges)
        }
        return positions
    }
}
