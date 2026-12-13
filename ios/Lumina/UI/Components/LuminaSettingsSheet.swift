import LuminaKit
import SwiftUI

struct LuminaSettingsSheet: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var store: LuminaStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Appearance (Bioluminescent Neural)") {
                    Picker("Theme", selection: $appState.appearance) {
                        ForEach(LuminaAppearance.allCases) { mode in
                            Text(mode.label).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("Local LLM Engine (llama.cpp + Metal)") {
                    Picker("Active Model", selection: $appState.selectedModel) {
                        ForEach(LocalLLMModel.allCases) { model in
                            VStack(alignment: .leading) {
                                Text(model.rawValue)
                                Text(model.footprintLabel)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .tag(model)
                        }
                    }
                }

                Section("On-Device Knowledge Vault") {
                    LabeledContent("Total Nodes", value: "\(store.nodes.count)")
                    LabeledContent("Semantic Edges", value: "\(store.edges.count)")
                    LabeledContent("Active Branch", value: store.activeBranchId)
                    LabeledContent("Vector Clock", value: "\(store.vectorClock.totalOperations) ops")
                    LabeledContent("Engine Bridge", value: RustBridge.shared.backendDescription)

                    Button("Replay Spatial Onboarding") {
                        UserDefaults.standard.set(false, forKey: "lumina.hasCompletedOnboarding")
                        dismiss()
                    }

                    Button("Restore Curated Demo Brain", role: .destructive) {
                        luminaImpact(.medium)
                        store.restoreDemoBrain()
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.voidCanvas.ignoresSafeArea())
            .navigationTitle("Lumina Vault")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
