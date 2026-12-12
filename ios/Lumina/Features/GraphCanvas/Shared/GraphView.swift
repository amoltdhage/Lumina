import LuminaKit
import SwiftUI
#if os(iOS)
import SceneKit
#elseif os(visionOS)
import RealityKit
#endif

/// SCREEN 1: The Neural Nexus — Main 3D/2.5D Knowledge Graph Canvas.
struct GraphCanvas: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var store: LuminaStore
    @StateObject private var vm = GraphViewModel()

    #if os(visionOS)
    @Environment(\.openImmersiveSpace) private var openImmersiveSpace
    #endif

    var body: some View {
        ZStack {
            // True Void OLED Canvas
            Color.voidCanvas.ignoresSafeArea()

            // Subtle radial bioluminescent ambient glow behind the 3D network
            RadialGradient(
                colors: [Color.axonBlue.opacity(0.14), Color.dendriteViolet.opacity(0.08), Color.clear],
                center: .center,
                startRadius: 20,
                endRadius: 340
            )
            .ignoresSafeArea()

            // 3D/2.5D Interactive Graph
            GraphSceneView(
                nodes: store.nodes.filter { vm.activeKinds.contains($0.kind) },
                edges: store.edges,
                viewModel: vm,
                focusedNode: $appState.focusedNode
            )
            .ignoresSafeArea()

            // Top Spatial Toolbar + HUD
            VStack(spacing: 10) {
                HStack(spacing: 10) {
                    NeuralToolbarButton(icon: "magnifyingglass", accessibilityLabel: "Hybrid Search") {
                        appState.showSearchSheet = true
                    }
                    NeuralToolbarButton(icon: "mic.fill", accessibilityLabel: "Voice Capture") {
                        appState.selectedTab = .capture
                    }
                    NeuralToolbarButton(icon: "doc.badge.plus", accessibilityLabel: "Capture Note") {
                        appState.selectedTab = .capture
                    }

                    Spacer()

                    NeuralToolbarButton(
                        icon: vm.isPhysicsRunning ? "pause.fill" : "play.fill",
                        isActive: vm.isPhysicsRunning,
                        accessibilityLabel: "Toggle Graph Physics"
                    ) {
                        vm.isPhysicsRunning.toggle()
                    }

                    NeuralToolbarButton(icon: "arrow.triangle.2.circlepath", accessibilityLabel: "Relayout Graph") {
                        vm.relayout(nodes: store.nodes, edges: store.edges)
                    }

                    NeuralToolbarButton(icon: "slider.horizontal.3", accessibilityLabel: "Filter Node Types") {
                        vm.showFilterSheet = true
                    }

                    NeuralToolbarButton(icon: "gearshape.fill", accessibilityLabel: "Vault Settings") {
                        appState.showSettingsSheet = true
                    }

                    #if os(visionOS)
                    NeuralToolbarButton(icon: "visionpro", isActive: true, accessibilityLabel: "Open Immersive Space") {
                        Task { await openImmersiveSpace(id: "GraphVolume") }
                    }
                    #endif
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(Color.glassStroke, lineWidth: 0.8)
                )
                .padding(.horizontal)

                // Compact live telemetry bar
                HStack(spacing: 12) {
                    Label("\(store.nodes.count) nodes", systemImage: "circle.hexagongrid.fill")
                        .foregroundStyle(Color.axonBlue)
                    Label("\(store.edges.count) synapses", systemImage: "point.3.connected.trianglepath.dotted")
                        .foregroundStyle(Color.dendriteViolet)
                    Spacer()
                    Text(vm.layoutEngine.usesMetal ? "METAL 120Hz" : "PHYSICS 120Hz")
                        .foregroundStyle(Color.myelinGreen)
                }
                .font(LuminaTheme.Typography.micro)
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(Color.voidElevated.opacity(0.82), in: Capsule())
                .overlay(Capsule().strokeBorder(Color.glassStroke, lineWidth: 0.6))
                .padding(.horizontal)

                Spacer()
            }
            .padding(.top, 8)

            // Focused Node Panel (Bottom)
            if let focused = appState.focusedNode {
                VStack {
                    Spacer()
                    let neighborEdges = store.neighbors(of: focused.id)
                    let avgStrength = neighborEdges.isEmpty
                        ? 0.0
                        : neighborEdges.map(\.weight).reduce(0, +) / Float(neighborEdges.count)

                    NodeDetailPanel(
                        node: focused,
                        neighborCount: neighborEdges.count,
                        avgWeight: avgStrength,
                        onAskAI: { appState.askAboutNode(focused) },
                        onLink: {
                            vm.linkSourceNode = focused
                            vm.showLinkPicker = true
                        },
                        onDismiss: { appState.focusedNode = nil }
                    )
                    .padding(.horizontal)
                    .padding(.bottom, 12)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
                .animation(LuminaTheme.Motion.panelSlide, value: appState.focusedNode?.id)
            }
        }
        .onAppear {
            vm.syncNodes(store.nodes, edges: store.edges)
        }
        .onChange(of: store.nodes.count) { _, _ in
            vm.syncNodes(store.nodes, edges: store.edges)
        }
        .sheet(isPresented: $vm.showFilterSheet) {
            GraphFilterSheet(viewModel: vm)
                .presentationDetents([.medium])
        }
        .sheet(isPresented: $vm.showLinkPicker) {
            if let source = vm.linkSourceNode {
                LinkTargetPickerSheet(sourceNode: source)
                    .environmentObject(store)
                    .presentationDetents([.medium, .large])
            }
        }
    }
}

private struct GraphFilterSheet: View {
    @ObservedObject var viewModel: GraphViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List(NodeKind.allCases) { kind in
                Button {
                    viewModel.toggleKind(kind)
                } label: {
                    HStack(spacing: 12) {
                        BioluminescentNodeBadge(kind: kind, size: 34)
                        Text(kind.displayName)
                            .foregroundStyle(Color.thoughtPrimary)
                        Spacer()
                        if viewModel.activeKinds.contains(kind) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(Color.axonBlue)
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.voidCanvas.ignoresSafeArea())
            .navigationTitle("Filter Neural Layers")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

private struct LinkTargetPickerSheet: View {
    let sourceNode: ThoughtNode
    @EnvironmentObject private var store: LuminaStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List(store.nodes.filter { $0.id != sourceNode.id }) { target in
                Button {
                    store.linkNodes(sourceId: sourceNode.id, targetId: target.id)
                    dismiss()
                } label: {
                    HStack(spacing: 12) {
                        BioluminescentNodeBadge(kind: target.kind, size: 34)
                        VStack(alignment: .leading) {
                            Text(target.title)
                                .foregroundStyle(Color.thoughtPrimary)
                            Text(target.kind.displayName)
                                .font(LuminaTheme.Typography.micro)
                                .foregroundStyle(Color.thoughtSecondary)
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.voidCanvas.ignoresSafeArea())
            .navigationTitle("Link \"\(sourceNode.title)\"")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Platform Scene Views

#if os(iOS)
struct GraphSceneView: UIViewRepresentable {
    let nodes: [ThoughtNode]
    let edges: [ThoughtEdge]
    @ObservedObject var viewModel: GraphViewModel
    @Binding var focusedNode: ThoughtNode?

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        let scene = GraphScene()
        view.scene = scene
        view.allowsCameraControl = true
        view.autoenablesDefaultLighting = true
        view.backgroundColor = .clear
        view.rendersContinuously = true
        view.preferredFramesPerSecond = 120

        let tap = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleTap(_:)))
        view.addGestureRecognizer(tap)

        let longPress = UILongPressGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleLongPress(_:)))
        view.addGestureRecognizer(longPress)

        context.coordinator.sceneView = view
        context.coordinator.startPhysicsLoop()
        return view
    }

    func updateUIView(_ uiView: SCNView, context: Context) {
        context.coordinator.latestNodes = nodes
        context.coordinator.latestEdges = edges
        context.coordinator.focusedNodeId = focusedNode?.id
        (uiView.scene as? GraphScene)?.sync(
            nodes: nodes,
            edges: edges,
            positions: viewModel.positions,
            focusedNodeId: focusedNode?.id
        )
    }

    static func dismantleUIView(_ uiView: SCNView, coordinator: Coordinator) {
        coordinator.stopPhysicsLoop()
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(viewModel: viewModel, focusedNode: $focusedNode)
    }

    @MainActor
    final class Coordinator: NSObject {
        weak var sceneView: SCNView?
        let viewModel: GraphViewModel
        var focusedNode: Binding<ThoughtNode?>
        var latestNodes: [ThoughtNode] = []
        var latestEdges: [ThoughtEdge] = []
        var focusedNodeId: String?
        private let physicsEngine = PhysicsEngine()

        init(viewModel: GraphViewModel, focusedNode: Binding<ThoughtNode?>) {
            self.viewModel = viewModel
            self.focusedNode = focusedNode
        }

        func startPhysicsLoop() {
            physicsEngine.start { [weak self] in
                guard let self else { return }
                self.viewModel.stepPhysics(edges: self.latestEdges)
                (self.sceneView?.scene as? GraphScene)?.sync(
                    nodes: self.latestNodes,
                    edges: self.latestEdges,
                    positions: self.viewModel.positions,
                    focusedNodeId: self.focusedNodeId
                )
            }
        }

        func stopPhysicsLoop() {
            physicsEngine.stop()
        }

        @objc func handleTap(_ gesture: UITapGestureRecognizer) {
            guard let view = sceneView else { return }
            let point = gesture.location(in: view)
            let hits = view.hitTest(point, options: [.searchMode: SCNHitTestSearchMode.all.rawValue])
            for hit in hits {
                var current: SCNNode? = hit.node
                while let candidate = current {
                    if let sprite = candidate as? NodeSprite {
                        focusedNode.wrappedValue = sprite.thoughtNode
                        return
                    }
                    current = candidate.parent
                }
            }
        }

        @objc func handleLongPress(_ gesture: UILongPressGestureRecognizer) {
            guard gesture.state == .began, let view = sceneView else { return }
            let point = gesture.location(in: view)
            let hits = view.hitTest(point, options: [.searchMode: SCNHitTestSearchMode.all.rawValue])
            for hit in hits {
                var current: SCNNode? = hit.node
                while let candidate = current {
                    if let sprite = candidate as? NodeSprite {
                        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
                        focusedNode.wrappedValue = sprite.thoughtNode
                        return
                    }
                    current = candidate.parent
                }
            }
        }
    }
}
#elseif os(visionOS)
struct GraphSceneView: View {
    let nodes: [ThoughtNode]
    let edges: [ThoughtEdge]
    @ObservedObject var viewModel: GraphViewModel
    @Binding var focusedNode: ThoughtNode?

    var body: some View {
        RealityView { content in
            let root = Entity()
            for node in nodes {
                let pos = viewModel.positions[node.id] ?? .zero
                root.addChild(NodeEntity(thoughtNode: node, position: pos))
            }
            content.add(root)
        }
        .spatialNodeGestures { node in
            focusedNode = node
        }
    }
}
#endif
