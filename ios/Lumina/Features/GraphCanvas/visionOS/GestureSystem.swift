#if os(visionOS)
import LuminaKit
import RealityKit
import SwiftUI

struct SpatialGestureModifier: ViewModifier {
    let onFocusNode: (ThoughtNode) -> Void

    func body(content: Content) -> some View {
        content
            .gesture(
                SpatialTapGesture()
                    .targetedToAnyEntity()
                    .onEnded { value in
                        if let nodeEntity = value.entity as? NodeEntity {
                            onFocusNode(nodeEntity.thoughtNode)
                        }
                    }
            )
            .gesture(
                DragGesture()
                    .targetedToAnyEntity()
                    .onChanged { value in
                        guard let parent = value.entity.parent else { return }
                        value.entity.position = value.convert(value.location3D, from: .local, to: parent)
                    }
            )
    }
}

extension View {
    func spatialNodeGestures(onFocusNode: @escaping (ThoughtNode) -> Void) -> some View {
        modifier(SpatialGestureModifier(onFocusNode: onFocusNode))
    }
}
#endif
