#if os(visionOS)
import LuminaKit
import RealityKit
import SwiftUI

struct GraphVolume: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var store: LuminaStore
    @Environment(\.dismissImmersiveSpace) private var dismissImmersiveSpace

    var body: some View {
        RealityView { content in
            let root = Entity()
            root.position = [0, 1.35, -1.6]
            let positions = store.computeInitialLayout()
            let posMap = Dictionary(uniqueKeysWithValues: positions.map { ($0.nodeId, $0.position) })

            for node in store.nodes {
                let pos = posMap[node.id] ?? .zero
                let entity = NodeEntity(thoughtNode: node, position: pos)
                root.addChild(entity)
            }
            content.add(root)
        }
        .spatialNodeGestures { node in
            appState.focusedNode = node
        }
        .overlay(alignment: .bottom) {
            HStack(spacing: 16) {
                Button("Exit Spatial Space") {
                    Task {
                        await dismissImmersiveSpace()
                    }
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
            .glassBackgroundEffect()
        }
    }
}
#endif
