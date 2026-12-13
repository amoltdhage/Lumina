#if os(iOS)
import LuminaKit
import SceneKit
import UIKit

final class GraphScene: SCNScene {
    private var nodeSprites: [String: NodeSprite] = [:]
    private var edgeNodes: [SCNNode] = []
    private let graphRoot = SCNNode()
    private let edgesRoot = SCNNode()
    private let starfieldRoot = SCNNode()
    private let cameraNode = SCNNode()
    private var lastFocusedId: String?

    override init() {
        super.init()
        setupEnvironment()
        setupStarfield()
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

        rootNode.addChildNode(starfieldRoot)
        rootNode.addChildNode(edgesRoot)
        rootNode.addChildNode(graphRoot)
    }

    private func setupStarfield() {
        let starSphere = SCNSphere(radius: 0.014)
        let starMat = SCNMaterial()
        starMat.diffuse.contents = UIColor(red: 0.58, green: 0.76, blue: 1.0, alpha: 0.45)
        starMat.emission.contents = UIColor(red: 0.4, green: 0.6, blue: 1.0, alpha: 0.35)
        starSphere.materials = [starMat]

        for idx in 0..<56 {
            let star = SCNNode(geometry: starSphere)
            let theta = Float(idx) * 2.39996
            let r: Float = 8.0 + Float(idx % 7) * 1.4
            let y = Float((idx % 11) - 5) * 1.3
            star.position = SCNVector3(cos(theta) * r, y, sin(theta) * r)
            starfieldRoot.addChildNode(star)
        }
    }

    func sync(
        nodes: [ThoughtNode],
        edges: [ThoughtEdge],
        positions: [String: SIMD3<Float>],
        focusedNodeId: String?
    ) {
        let activeIds = Set(nodes.map(\.id))
        let hasActiveFocus = focusedNodeId != nil

        var neighborIds: Set<String> = []
        if let focusedNodeId {
            for edge in edges {
                if edge.source == focusedNodeId { neighborIds.insert(edge.target) }
                if edge.target == focusedNodeId { neighborIds.insert(edge.source) }
            }
        }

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
            sprite.setFocused(
                node.id == focusedNodeId,
                isNeighbor: neighborIds.contains(node.id),
                hasActiveFocus: hasActiveFocus
            )
        }

        // Smooth camera glide when selection changes
        if focusedNodeId != lastFocusedId {
            lastFocusedId = focusedNodeId
            if let focusedNodeId, let targetPos = positions[focusedNodeId] {
                let targetCam = SCNVector3(targetPos.x * 0.45, targetPos.y * 0.45 + 0.25, targetPos.z + 5.6)
                cameraNode.runAction(SCNAction.move(to: targetCam, duration: 0.45))
            } else {
                cameraNode.runAction(SCNAction.move(to: SCNVector3(0, 0.3, 7.2), duration: 0.45))
            }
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
            let edgeNode = makeEdgeNode(
                from: start,
                to: end,
                kind: edge.kind,
                weight: edge.weight,
                highlighted: isFocusedEdge,
                dimmed: hasActiveFocus && !isFocusedEdge
            )
            edgesRoot.addChildNode(edgeNode)
            edgeNodes.append(edgeNode)
        }
    }

    private func makeEdgeNode(
        from start: SIMD3<Float>,
        to end: SIMD3<Float>,
        kind: EdgeKind,
        weight: Float,
        highlighted: Bool,
        dimmed: Bool
    ) -> SCNNode {
        let vector = end - start
        let distance = CGFloat(simd_length(vector))
        guard distance > 0.01 else { return SCNNode() }

        let radius = CGFloat(0.006 + weight * (highlighted ? 0.018 : 0.012))
        let cylinder = SCNCylinder(radius: radius, height: distance)
        let mat = SCNMaterial()

        let baseColor: UIColor = {
            switch kind {
            case .semanticSimilarity:
                return UIColor(red: 0.0, green: 0.83, blue: 1.0, alpha: 1.0)
            case .explicitLink:
                return UIColor(red: 0.98, green: 0.75, blue: 0.14, alpha: 1.0)
            case .citation:
                return UIColor(red: 0.66, green: 0.33, blue: 0.97, alpha: 1.0)
            case .causal:
                return UIColor(red: 0.13, green: 0.77, blue: 0.37, alpha: 1.0)
            case .temporalProximity, .coReference:
                return UIColor(red: 0.45, green: 0.55, blue: 0.95, alpha: 1.0)
            }
        }()

        let alpha: CGFloat = highlighted ? 0.92 : (dimmed ? 0.12 : 0.38)
        mat.diffuse.contents = baseColor.withAlphaComponent(alpha)
        mat.emission.contents = baseColor.withAlphaComponent(highlighted ? 0.7 : (dimmed ? 0.05 : 0.25))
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
