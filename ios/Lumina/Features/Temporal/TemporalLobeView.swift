import LuminaKit
import SwiftUI

/// SCREEN 4: Temporal Lobe — Time-Travel Graph & Git-like Knowledge Branching.
struct TemporalLobeView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var store: LuminaStore
    @StateObject private var vm = TemporalViewModel()

    var body: some View {
        let cutoff = vm.selectedDate(for: store.nodes)
        let activity = store.timelineActivity(at: cutoff)

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    // Timeline Scrubber Card
                    GlassCard(accent: .synapseGold) {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Label("TEMPORAL SCRUBBER", systemImage: "clock.arrow.circlepath")
                                    .font(LuminaTheme.Typography.micro)
                                    .foregroundStyle(Color.synapseGoldEnd)
                                Spacer()
                                Text(cutoff, format: .dateTime.month(.abbreviated).day().year())
                                    .font(LuminaTheme.Typography.caption)
                                    .foregroundStyle(Color.thoughtPrimary)
                            }

                            Slider(value: $vm.timelineProgress, in: 0.0...1.0)
                                .tint(.synapseGoldEnd)
                                .onChange(of: Int(vm.timelineProgress * 20)) { _, _ in
                                    luminaImpact(.selection)
                                }

                            HStack {
                                Text("90d ago")
                                Spacer()
                                Text("60d ago")
                                Spacer()
                                Text("30d ago")
                                Spacer()
                                Text("Today")
                            }
                            .font(LuminaTheme.Typography.micro)
                            .foregroundStyle(Color.thoughtMuted)
                        }
                    }

                    // 2.5D Temporal Graph Snapshot Canvas
                    GlassCard(padding: 0, cornerRadius: 22) {
                        ZStack(alignment: .topLeading) {
                            TemporalGraphCanvas(
                                nodes: store.nodes,
                                edges: store.edges,
                                cutoffDate: cutoff
                            )
                            .frame(height: 250)

                            HStack(spacing: 12) {
                                legendDot(color: .axonBlue, text: "Active")
                                legendDot(color: .thoughtMuted, text: "Ghost (Future)")
                                legendDot(color: .synapseGoldEnd, text: "New Synapse")
                            }
                            .padding(12)
                        }
                    }

                    // Activity Summary Row
                    HStack(spacing: 12) {
                        statTile(value: "\(activity.visibleNodes)", label: "Nodes Active", gradient: .axonBlue)
                        statTile(value: "\(activity.visibleEdges)", label: "Edges Formed", gradient: .dendriteViolet)
                        statTile(value: "\(activity.ghostNodes)", label: "Ghost Future", gradient: .synapseGold)
                    }

                    // Controls + Branches
                    HStack(spacing: 10) {
                        NeuralPillButton(
                            title: vm.isPlayingEvolution ? "Pause" : "Play Evolution",
                            icon: vm.isPlayingEvolution ? "pause.fill" : "play.fill",
                            gradient: .axonBlue
                        ) {
                            vm.togglePlayback()
                        }

                        NeuralPillButton(
                            title: "Branch Graph",
                            icon: "arrow.triangle.branch",
                            gradient: .dendriteViolet
                        ) {
                            vm.newBranchName = "branch-\(store.branches.count + 1)"
                            vm.showBranchSheet = true
                        }
                    }

                    // Active Branches List
                    VStack(alignment: .leading, spacing: 8) {
                        Text("KNOWLEDGE BRANCHES")
                            .font(LuminaTheme.Typography.micro)
                            .foregroundStyle(Color.thoughtMuted)

                        ForEach(store.branches) { branch in
                            Button {
                                luminaImpact(.light)
                                store.switchBranch(branch.id)
                            } label: {
                                GlassCard(padding: 12, cornerRadius: 14) {
                                    HStack {
                                        Image(systemName: "arrow.triangle.branch")
                                            .foregroundStyle(
                                                branch.id == store.activeBranchId ? Color.myelinGreen : Color.thoughtSecondary
                                            )
                                        Text(branch.name)
                                            .font(LuminaTheme.Typography.subheadline)
                                            .foregroundStyle(Color.thoughtPrimary)
                                        Spacer()
                                        if branch.id == store.activeBranchId {
                                            Text("ACTIVE")
                                                .font(LuminaTheme.Typography.micro)
                                                .foregroundStyle(Color.myelinGreen)
                                        }
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding()
            }
            .background(Color.voidCanvas.ignoresSafeArea())
            .navigationTitle("Temporal Lobe")
            .sheet(isPresented: $vm.showBranchSheet) {
                NavigationStack {
                    Form {
                        Section("Fork Graph at \(cutoff.formatted(date: .abbreviated, time: .omitted))") {
                            TextField("Branch Name", text: $vm.newBranchName)
                        }
                    }
                    .scrollContentBackground(.hidden)
                    .background(Color.voidCanvas.ignoresSafeArea())
                    .navigationTitle("Branch Knowledge")
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Cancel") { vm.showBranchSheet = false }
                        }
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Create") {
                                let name = vm.newBranchName.isEmpty ? "what-if" : vm.newBranchName
                                _ = store.createBranch(name: name, at: cutoff)
                                vm.showBranchSheet = false
                            }
                        }
                    }
                }
                .presentationDetents([.medium])
            }
        }
    }

    private func legendDot(color: Color, text: String) -> some View {
        HStack(spacing: 5) {
            Circle().fill(color).frame(width: 7, height: 7)
            Text(text)
                .font(LuminaTheme.Typography.micro)
                .foregroundStyle(Color.thoughtSecondary)
        }
    }

    private func statTile(value: String, label: String, gradient: LinearGradient) -> some View {
        GlassCard(padding: 12, cornerRadius: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(value)
                    .font(LuminaTheme.Typography.title)
                    .foregroundStyle(gradient)
                Text(label)
                    .font(LuminaTheme.Typography.micro)
                    .foregroundStyle(Color.thoughtSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct TemporalGraphCanvas: View {
    let nodes: [ThoughtNode]
    let edges: [ThoughtEdge]
    let cutoffDate: Date

    var body: some View {
        Canvas { context, size in
            let count = max(nodes.count, 1)
            var points: [String: CGPoint] = [:]

            for (idx, node) in nodes.enumerated() {
                let angle = (Double(idx) / Double(count)) * .pi * 2.0
                let radiusX = size.width * 0.34 * (0.72 + 0.25 * Double(idx % 2))
                let radiusY = size.height * 0.32 * (0.72 + 0.25 * Double((idx + 1) % 2))
                let pt = CGPoint(
                    x: size.width / 2 + cos(angle) * radiusX,
                    y: size.height / 2 + sin(angle) * radiusY
                )
                points[node.id] = pt
            }

            let visibleIds = Set(nodes.filter { $0.createdAt <= cutoffDate }.map(\.id))

            // Edges
            for edge in edges {
                guard let start = points[edge.source], let end = points[edge.target] else { continue }
                let active = visibleIds.contains(edge.source) && visibleIds.contains(edge.target)
                var path = Path()
                path.move(to: start)
                let control = CGPoint(x: (start.x + end.x) / 2, y: (start.y + end.y) / 2 - 14)
                path.addQuadCurve(to: end, control: control)
                context.stroke(
                    path,
                    with: .color(active ? Color.axonBlue.opacity(0.65) : Color.thoughtMuted.opacity(0.14)),
                    lineWidth: active ? 1.8 : 0.8
                )
            }

            // Nodes
            for node in nodes {
                guard let pt = points[node.id] else { continue }
                let active = node.createdAt <= cutoffDate
                let radius: CGFloat = active ? 9 : 6
                let rect = CGRect(x: pt.x - radius, y: pt.y - radius, width: radius * 2, height: radius * 2)
                if active {
                    let aura = CGRect(x: pt.x - radius * 1.9, y: pt.y - radius * 1.9, width: radius * 3.8, height: radius * 3.8)
                    context.fill(Path(ellipseIn: aura), with: .color(LuminaTheme.accentColor(for: node.kind).opacity(0.22)))
                    context.fill(Path(ellipseIn: rect), with: .color(LuminaTheme.accentColor(for: node.kind)))
                } else {
                    context.stroke(Path(ellipseIn: rect), with: .color(Color.thoughtMuted.opacity(0.35)), lineWidth: 1.0)
                }
            }
        }
        .background(Color.voidElevated)
    }
}
