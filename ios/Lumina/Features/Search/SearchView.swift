import LuminaKit
import SwiftUI

struct SearchView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var store: LuminaStore
    @StateObject private var vm = SearchViewModel()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        filterPill(title: "All", kind: nil)
                        ForEach(NodeKind.allCases) { kind in
                            filterPill(title: kind.displayName, kind: kind)
                        }
                    }
                    .padding(.horizontal)
                }

                List(vm.results) { item in
                    Button {
                        luminaImpact(.light)
                        dismiss()
                        appState.focusInGraph(item.node)
                    } label: {
                        HStack(spacing: 12) {
                            BioluminescentNodeBadge(kind: item.node.kind, size: 38)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(item.node.title)
                                    .font(LuminaTheme.Typography.subheadline)
                                    .foregroundStyle(Color.thoughtPrimary)
                                Text(item.node.content)
                                    .font(LuminaTheme.Typography.caption)
                                    .foregroundStyle(Color.thoughtSecondary)
                                    .lineLimit(2)
                                HStack(spacing: 10) {
                                    Text(String(format: "VEC %.2f", item.vectorSimilarity))
                                        .foregroundStyle(Color.axonBlue)
                                    Text(String(format: "BM25 %.2f", item.bm25Score))
                                        .foregroundStyle(Color.dendriteViolet)
                                    Text(String(format: "SCORE %.2f", item.score))
                                        .foregroundStyle(Color.myelinGreen)
                                }
                                .font(LuminaTheme.Typography.micro)
                            }
                        }
                    }
                    .listRowBackground(Color.voidElevated)
                }
                .scrollContentBackground(.hidden)
            }
            .background(Color.voidCanvas.ignoresSafeArea())
            .navigationTitle("Hybrid Search")
            .searchable(text: $vm.query, prompt: "Semantic vector + BM25 search...")
            .onAppear { vm.runSearch(in: store) }
            .onChange(of: vm.query) { _, _ in vm.runSearch(in: store) }
            .onChange(of: vm.selectedKind) { _, _ in vm.runSearch(in: store) }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func filterPill(title: String, kind: NodeKind?) -> some View {
        let active = vm.selectedKind == kind
        return Button {
            vm.selectedKind = kind
        } label: {
            Text(title)
                .font(LuminaTheme.Typography.micro)
                .foregroundStyle(active ? .white : Color.thoughtSecondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(active ? AnyShapeStyle(LinearGradient.axonBlue) : AnyShapeStyle(Color.voidElevated), in: Capsule())
                .overlay(Capsule().strokeBorder(Color.glassStroke, lineWidth: 0.7))
        }
        .buttonStyle(.plain)
    }
}
