#if os(visionOS)
import LuminaKit
import RealityKit
import UIKit

@MainActor
final class NodeEntity: Entity, HasModel, HasCollision {
    let thoughtNode: ThoughtNode

    init(thoughtNode: ThoughtNode, position: SIMD3<Float>) {
        self.thoughtNode = thoughtNode
        super.init()

        self.name = thoughtNode.id
        self.position = position * 0.25

        let radius = Float(NodeVisual.radius(for: thoughtNode.kind)) * 0.28
        let mesh = MeshResource.generateSphere(radius: radius)
        var material = SimpleMaterial()
        material.color = .init(tint: NodeVisual.uiColor(for: thoughtNode.kind))
        material.roughness = 0.22
        material.metallic = 0.4

        self.model = ModelComponent(mesh: mesh, materials: [material])
        self.collision = CollisionComponent(shapes: [.generateSphere(radius: radius * 1.4)])
        self.components.set(InputTargetComponent())
        self.components.set(HoverEffectComponent())
    }

    @available(*, unavailable)
    required init() {
        fatalError("init() has not been implemented")
    }
}
#endif
