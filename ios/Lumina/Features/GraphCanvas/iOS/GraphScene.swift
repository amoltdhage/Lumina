#if os(iOS)
import LuminaKit
import SceneKit
import UIKit

final class GraphScene: SCNScene {
    private var nodeSprites: [String: NodeSprite] = [:]
    private var edgeNodes: [SCNNode] = []
    private let graphRoot = SCNNode()
    private let edgesRoot = SCNNode()
    private let cameraNode = SCNNode()

    override init() {
        super.init()
        setupEnvironment()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupEnvironment() {
        background.contents = UIColor.clear

        cameraNode.camera = SCNCamera()
        cameraNode.camera?.zNear = 0.1
        cameraNode.camera?.zFar = 100
        cameraNode.position = SCNVector3(0, 0.3, 7.2)
        rootNode.addChildNode(cameraNode)

        let ambient = SCNLight()
        ambient.type = .ambient
        ambient.color = UIColor(red: 0.35, green: 0.45, blue: 0.75, alpha: 1)
        ambient.intensity = 450
        let ambientNode = SCNNode()
        ambientNode.light = ambient
        rootNode.addChildNode(ambientNode)

        let keyLight = SCNLight()
        keyLight.type = .omni
        keyLight.color = UIColor(red: 0.0, green: 0.83, blue: 1.0, alpha: 1)
        keyLight.intensity = 900
        let keyNode = SCNNode()
        keyNode.light = keyLight
        keyNode.position = SCNVector3(4, 5, 6)
        rootNode.addChildNode(keyNode)

        rootNode.addChildNode(edgesRoot)
        rootNode.addChildNode(graphRoot)
    }

    func sync(
        nodes: [ThoughtNode],
        edges: [ThoughtEdge],
        positions: [String: SIMD3<Float>],
        focusedNodeId: String?
    ) {
        let activeIds = Set(nodes.map(\.id))

        // Remove stale sprites
        for (id, sprite) in nodeSprites where !activeIds.contains(id) {
            sprite.removeFromParentNode()
            nodeSprites.removeValue(forKey: id)
        }

        // Create or update node sprites
        for node in nodes {
            let sprite: NodeSprite
            if let existing = nodeSprites[node.id] {
                sprite = existing
            } else {
                sprite = NodeSprite(thoughtNode: node)
                nodeSprites[node.id] = sprite
                graphRoot.addChildNode(sprite)
            }

            if let pos = positions[node.id] {
                sprite.position = SCNVector3(pos.x, pos.y, pos.z)
            }
            sprite.setFocused(node.id == focusedNodeId)
        }

        // Rebuild edge cylinders efficiently
        edgeNodes.forEach { $0.removeFromParentNode() }
        edgeNodes.removeAll(keepingCapacity: true)

        for edge in edges {
            guard activeIds.contains(edge.source),
                  activeIds.contains(edge.target),
                  let start = positions[edge.source],
                  let end = positions[edge.target]
            else { continue }

            let isFocusedEdge = (edge.source == focusedNodeId || edge.target == focusedNodeId)
            let edgeNode = makeEdgeNode(from: start, to: end, weight: edge.weight, highlighted: isFocusedEdge)
            edgesRoot.addChildNode(edgeNode)
            edgeNodes.append(edgeNode)
        }
    }

    private func makeEdgeNode(from start: SIMD3<Float>, to end: SIMD3<Float>, weight: Float, highlighted: Bool) -> SCNNode {
        let vector = end - start
        let distance = CGFloat(simd_length(vector))
        guard distance > 0.01 else { return SCNNode() }

        let radius = CGFloat(0.006 + weight * 0.014)
        let cylinder = SCNCylinder(radius: radius, height: distance)
        let mat = SCNMaterial()
        let tint = highlighted
            ? UIColor(red: 0.0, green: 0.83, blue: 1.0, alpha: 0.88)
            : UIColor(red: 0.45, green: 0.35, blue: 0.95, alpha: 0.36)
        mat.diffuse.contents = tint
        mat.emission.contents = tint.withAlphaComponent(highlighted ? 0.6 : 0.22)
        cylinder.materials = [mat]

        let node = SCNNode(geometry: cylinder)
        let midpoint = (start + end) * 0.5
        node.position = SCNVector3(midpoint.x, midpoint.y, midpoint.z)

        let up = SIMD3<Float>(0, 1, 0)
        let dir = simd_normalize(vector)
        let dot = simd_dot(up, dir)
        if abs(dot + 1.0) < 0.0001 {
            node.orientation = SCNQuaternion(1, 0, 0, Float.pi)
        } else if abs(dot - 1.0) > 0.0001 {
            let axis = simd_normalize(simd_cross(up, dir))
            let angle = acos(min(max(dot, -1), 1))
            node.orientation = SCNQuaternion(axis.x, axis.y, axis.z, angle)
        }

        return node
    }
}
#endif
