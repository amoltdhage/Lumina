#if os(iOS)
import LuminaKit
import SceneKit
import UIKit

final class NodeSprite: SCNNode {
    let thoughtNode: ThoughtNode
    private let coreSphere: SCNSphere
    private let auraSphere: SCNSphere
    private let labelNode: SCNNode

    init(thoughtNode: ThoughtNode) {
        self.thoughtNode = thoughtNode
        let baseRadius = NodeVisual.radius(for: thoughtNode.kind)
        let color = NodeVisual.uiColor(for: thoughtNode.kind)

        self.coreSphere = SCNSphere(radius: baseRadius)
        let coreMat = SCNMaterial()
        coreMat.diffuse.contents = color.withAlphaComponent(0.92)
        coreMat.emission.contents = color.withAlphaComponent(0.75)
        coreMat.specular.contents = UIColor.white
        coreMat.shininess = 0.85
        coreSphere.materials = [coreMat]

        self.auraSphere = SCNSphere(radius: baseRadius * 1.45)
        let auraMat = SCNMaterial()
        auraMat.diffuse.contents = color.withAlphaComponent(0.14)
        auraMat.emission.contents = color.withAlphaComponent(0.18)
        auraMat.transparency = 0.35
        auraMat.writesToDepthBuffer = false
        auraSphere.materials = [auraMat]

        let textGeometry = SCNText(string: thoughtNode.title, extrusionDepth: 0.01)
        textGeometry.font = UIFont.systemFont(ofSize: 0.16, weight: .semibold)
        textGeometry.flatness = 0.1
        let textMat = SCNMaterial()
        textMat.diffuse.contents = UIColor.white.withAlphaComponent(0.92)
        textMat.emission.contents = UIColor.white.withAlphaComponent(0.45)
        textGeometry.materials = [textMat]

        self.labelNode = SCNNode(geometry: textGeometry)
        let (minBound, maxBound) = textGeometry.boundingBox
        let width = maxBound.x - minBound.x
        labelNode.position = SCNVector3(-width / 2, Float(baseRadius) + 0.12, 0)
        labelNode.constraints = [SCNBillboardConstraint()]

        super.init()
        self.name = thoughtNode.id

        let coreNode = SCNNode(geometry: coreSphere)
        coreNode.name = thoughtNode.id
        let auraNode = SCNNode(geometry: auraSphere)
        auraNode.name = thoughtNode.id

        addChildNode(auraNode)
        addChildNode(coreNode)
        addChildNode(labelNode)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func setFocused(_ focused: Bool, isNeighbor: Bool = false, hasActiveFocus: Bool = false) {
        let targetScale: Float = focused ? 1.28 : (isNeighbor ? 1.08 : 1.0)
        let targetOpacity: CGFloat = (!hasActiveFocus || focused || isNeighbor) ? 1.0 : 0.34
        SCNTransaction.begin()
        SCNTransaction.animationDuration = 0.22
        scale = SCNVector3(targetScale, targetScale, targetScale)
        opacity = targetOpacity
        auraSphere.firstMaterial?.emission.intensity = focused ? 2.0 : (isNeighbor ? 1.2 : 0.7)
        SCNTransaction.commit()
    }
}
#endif
