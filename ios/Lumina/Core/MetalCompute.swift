import Foundation
import LuminaKit
import Metal
import simd

/// GPU-accelerated force-directed graph layout driver backed by `GraphLayout.metal`.
/// Automatically falls back to `ForceLayoutEngine` on CPU when Metal compute is unavailable.
final class MetalCompute: @unchecked Sendable {
    struct NodeGPU {
        var position: SIMD3<Float>
        var velocity: SIMD3<Float>
        var mass: Float
        var nodeId: UInt32
    }

    struct EdgeGPU {
        var source: UInt32
        var target: UInt32
        var weight: Float
        var restLength: Float
    }

    struct UniformsGPU {
        var deltaTime: Float
        var repulsionStrength: Float
        var attractionStrength: Float
        var damping: Float
        var centerGravity: Float
        var nodeCount: UInt32
        var edgeCount: UInt32
    }

    private let device: MTLDevice?
    private let commandQueue: MTLCommandQueue?
    private let pipelineState: MTLComputePipelineState?
    private let cpuFallback = ForceLayoutEngine()

    var isMetalAvailable: Bool {
        pipelineState != nil && commandQueue != nil
    }

    init() {
        guard let device = MTLCreateSystemDefaultDevice(),
              let queue = device.makeCommandQueue()
        else {
            self.device = nil
            self.commandQueue = nil
            self.pipelineState = nil
            return
        }

        let library: MTLLibrary?
        if let defaultLib = device.makeDefaultLibrary(),
           defaultLib.functionNames.contains("force_directed_layout") {
            library = defaultLib
        } else if let shaderURL = Bundle.main.url(forResource: "GraphLayout", withExtension: "metal"),
                  let source = try? String(contentsOf: shaderURL, encoding: .utf8) {
            library = try? device.makeLibrary(source: source, options: nil)
        } else {
            library = nil
        }

        guard let library,
              let function = library.makeFunction(name: "force_directed_layout"),
              let pipeline = try? device.makeComputePipelineState(function: function)
        else {
            self.device = nil
            self.commandQueue = nil
            self.pipelineState = nil
            return
        }
        self.device = device
        self.commandQueue = queue
        self.pipelineState = pipeline
    }

    func stepLayout(positions: inout [LayoutPos], edges: [ThoughtEdge]) {
        guard let device,
              let commandQueue,
              let pipelineState,
              positions.count > 1
        else {
            cpuFallback.step(positions: &positions, edges: edges)
            return
        }

        var idMap: [String: UInt32] = [:]
        idMap.reserveCapacity(positions.count)
        for (index, item) in positions.enumerated() {
            idMap[item.nodeId] = UInt32(index)
        }

        let gpuNodes: [NodeGPU] = positions.enumerated().map { idx, item in
            NodeGPU(position: item.position, velocity: item.velocity, mass: item.mass, nodeId: UInt32(idx))
        }

        let gpuEdges: [EdgeGPU] = edges.compactMap { edge in
            guard let s = idMap[edge.source], let t = idMap[edge.target] else { return nil }
            return EdgeGPU(
                source: s,
                target: t,
                weight: edge.weight,
                restLength: 1.6 * (1.25 - 0.5 * edge.weight)
            )
        }

        var uniforms = UniformsGPU(
            deltaTime: 0.016,
            repulsionStrength: 1.65,
            attractionStrength: 0.55,
            damping: 0.86,
            centerGravity: 0.14,
            nodeCount: UInt32(gpuNodes.count),
            edgeCount: UInt32(gpuEdges.count)
        )

        let nodeBufferLength = MemoryLayout<NodeGPU>.stride * gpuNodes.count
        let edgeBufferLength = max(MemoryLayout<EdgeGPU>.stride * max(gpuEdges.count, 1), MemoryLayout<EdgeGPU>.stride)

        guard let nodeBuffer = device.makeBuffer(bytes: gpuNodes, length: nodeBufferLength, options: .storageModeShared),
              let edgeBuffer = gpuEdges.isEmpty
                ? device.makeBuffer(length: edgeBufferLength, options: .storageModeShared)
                : device.makeBuffer(bytes: gpuEdges, length: edgeBufferLength, options: .storageModeShared),
              let commandBuffer = commandQueue.makeCommandBuffer(),
              let encoder = commandBuffer.makeComputeCommandEncoder()
        else {
            cpuFallback.step(positions: &positions, edges: edges)
            return
        }

        encoder.setComputePipelineState(pipelineState)
        encoder.setBuffer(nodeBuffer, offset: 0, index: 0)
        encoder.setBuffer(edgeBuffer, offset: 0, index: 1)
        encoder.setBytes(&uniforms, length: MemoryLayout<UniformsGPU>.stride, index: 2)

        let width = min(pipelineState.maxTotalThreadsPerThreadgroup, gpuNodes.count)
        let threadsPerGroup = MTLSize(width: max(width, 1), height: 1, depth: 1)
        let threadGroups = MTLSize(width: (gpuNodes.count + width - 1) / max(width, 1), height: 1, depth: 1)
        encoder.dispatchThreadgroups(threadGroups, threadsPerThreadgroup: threadsPerGroup)
        encoder.endEncoding()

        commandBuffer.commit()
        commandBuffer.waitUntilCompleted()

        let pointer = nodeBuffer.contents().bindMemory(to: NodeGPU.self, capacity: gpuNodes.count)
        for i in 0..<gpuNodes.count {
            positions[i].position = pointer[i].position
            positions[i].velocity = pointer[i].velocity
        }
    }
}
