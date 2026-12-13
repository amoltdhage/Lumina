#if os(visionOS)
import LuminaKit
import RealityKit
import SwiftUI

struct GraphVolume: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var store: LuminaStore
    @Environment(\.dismissImmersiveSpace) private var dismissImmersiveSpace
    @State private var volumeScale: CGFloat = 1.0

    var body: some View {
        RealityView { content in
            let root = Entity()
            root.position = [0, 1.35, -1.6]
            let positions = store.computeInitialLayout()
            let posMap = Dictionary(uniqueKeysWithValues: positions.map { ($0.nodeId, $0.position) })

            // Render spatial edge cylinders
            for edge in store.edges {
                guard let s = posMap[edge.source], let t = posMap[edge.target] else { continue }
                let start = s * 0.25
                let end = t * 0.25
                let diff = end - start
                let length = simd_length(diff)
                guard length > 0.005 else { continue }

                let mesh = MeshResource.generateCylinder(height: length, radius: 0.002 + edge.weight * 0.003)
                var mat = SimpleMaterial()
                mat.color = .init(tint: UIColor(red: 0.0, green: 0.83, blue: 1.0, alpha: 0.55))
                let edgeEntity = ModelEntity(mesh: mesh, materials: [mat])
                edgeEntity.position = (start + end) * 0.5
                edgeEntity.orientation = simd_quatf(from: [0, 1, 0], to: simd_normalize(diff))
                root.addChild(edgeEntity)
            }

            // Render NodeEntity spheres
            for node in store.nodes {
                let pos = posMap[node.id] ?? .zero
                let entity = NodeEntity(thoughtNode: node, position: pos)
                root.addChild(entity)
            }
            content.add(root)
        }
        .scaleEffect(volumeScale)
        .gesture(
            MagnifyGesture()
                .onChanged { value in
                    volumeScale = min(max(value.magnification, 0.55), 2.2)
                }
        )
        .spatialNodeGestures { node in
            appState.focusedNode = node
        }
        .overlay(alignment: .bottom) {
            HStack(spacing: 16) {
                if let focused = appState.focusedNode {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(focused.title)
                            .font(.headline)
                        Text("\(focused.kind.displayName) · \(store.neighbors(of: focused.id).count) synapses")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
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
