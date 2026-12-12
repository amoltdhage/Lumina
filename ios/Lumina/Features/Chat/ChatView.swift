import LuminaKit
import SwiftUI

/// SCREEN 2: Synapse Chat — On-device RAG conversation with clickable graph citations.
struct ChatView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var store: LuminaStore
    @StateObject private var vm = ChatViewModel()

    private let starterPrompts = [
        "How does my Swift actor isolation pattern compare to the Rust Sendable approach?",
        "How does Lumina sync CRDT deltas across my devices?",
        "Explain how the Metal force-directed shader achieves 120fps."
    ]

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 16) {
                            if vm.messages.isEmpty {
                                emptyStateView
                            }

                            ForEach(Array(vm.messages.enumerated()), id: \.element.id) { index, message in
                                messageRow(message, index: index)
                                    .id(message.id)
                            }
                        }
                        .padding()
                    }
                    .onChange(of: vm.messages.count) { _, _ in
                        if let last = vm.messages.last {
                            withAnimation {
                                proxy.scrollTo(last.id, anchor: .bottom)
                            }
                        }
                    }
                }

                composerBar
            }
            .background(Color.voidCanvas.ignoresSafeArea())
            .navigationTitle("Synapse Chat")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        ForEach(LocalLLMModel.allCases) { model in
                            Button {
                                appState.selectedModel = model
                            } label: {
                                Label(
                                    model.rawValue,
                                    systemImage: appState.selectedModel == model ? "checkmark.circle.fill" : "cpu"
                                )
                            }
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "cpu")
                            Text(appState.selectedModel.rawValue.components(separatedBy: " ").prefix(2).joined(separator: " "))
                            Image(systemName: "chevron.down")
                                .font(.caption2)
                        }
                        .font(LuminaTheme.Typography.micro)
                        .foregroundStyle(Color.dendriteViolet)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.dendriteViolet.opacity(0.14), in: Capsule())
                    }
                }
            }
            .onAppear {
                if let pending = appState.pendingChatPrompt {
                    appState.pendingChatPrompt = nil
                    vm.send(question: pending, model: appState.selectedModel, store: store)
                }
            }
        }
    }

    private var emptyStateView: some View {
        VStack(alignment: .leading, spacing: 14) {
            GlassCard(accent: .dendriteViolet) {
                VStack(alignment: .leading, spacing: 8) {
                    Label("Local-First RAG · \(appState.selectedModel.rawValue)", systemImage: "brain.head.profile")
                        .font(LuminaTheme.Typography.headline)
                        .foregroundStyle(Color.thoughtPrimary)
                    Text("Every answer runs locally over your SQLite + vector graph with verifiable node citations.")
                        .font(LuminaTheme.Typography.subheadline)
                        .foregroundStyle(Color.thoughtSecondary)
                }
            }

            Text("SUGGESTED GRAPH QUERIES")
                .font(LuminaTheme.Typography.micro)
                .foregroundStyle(Color.thoughtMuted)

            ForEach(starterPrompts, id: \.self) { prompt in
                Button {
                    luminaImpact(.light)
                    vm.send(question: prompt, model: appState.selectedModel, store: store)
                } label: {
                    HStack {
                        Text(prompt)
                            .font(LuminaTheme.Typography.subheadline)
                            .foregroundStyle(Color.thoughtPrimary)
                            .multilineTextAlignment(.leading)
                        Spacer()
                        Image(systemName: "arrow.up.right.circle.fill")
                            .foregroundStyle(Color.axonBlue)
                    }
                    .padding(14)
                    .background(Color.voidElevated, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(Color.glassStroke, lineWidth: 0.8)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    @ViewBuilder
    private func messageRow(_ message: ChatMessage, index: Int) -> some View {
        if message.isUser {
            HStack {
                Spacer(minLength: 40)
                Text(message.text)
                    .font(LuminaTheme.Typography.body)
                    .foregroundStyle(.white)
                    .padding(14)
                    .background(LinearGradient.axonBlue, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
        } else {
            VStack(alignment: .leading, spacing: 10) {
                if !message.citations.isEmpty {
                    Text("CITED GRAPH NODES (\(message.citations.count))")
                        .font(LuminaTheme.Typography.micro)
                        .foregroundStyle(Color.thoughtMuted)

                    ForEach(message.citations) { citation in
                        CitationView(
                            citation: citation,
                            onOpenNode: {
                                if let node = store.nodes.first(where: { $0.id == citation.nodeId }) {
                                    appState.focusInGraph(node)
                                }
                            },
                            onLinkNode: {
                                if let first = store.nodes.first, first.id != citation.nodeId {
                                    store.linkNodes(sourceId: first.id, targetId: citation.nodeId)
                                }
                            }
                        )
                    }
                }

                GlassCard(accent: .dendriteViolet) {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Label(message.modelName ?? appState.selectedModel.rawValue, systemImage: "sparkles")
                                .font(LuminaTheme.Typography.micro)
                                .foregroundStyle(Color.dendriteViolet)
                            Spacer()
                            if let latency = message.latencyMs, let conf = message.confidence {
                                Text("\(latency)ms · \(Int(conf * 100))% conf")
                                    .font(LuminaTheme.Typography.micro)
                                    .foregroundStyle(Color.thoughtSecondary)
                            }
                        }

                        Text(message.text.isEmpty ? "Synthesizing..." : message.text)
                            .font(LuminaTheme.Typography.body)
                            .foregroundStyle(Color.thoughtPrimary)

                        if !vm.isStreaming || index < vm.messages.count - 1 {
                            HStack(spacing: 10) {
                                Button {
                                    luminaImpact(.medium)
                                    vm.saveSynthesis(at: index, store: store)
                                } label: {
                                    Label(
                                        message.isSavedSynthesis ? "Saved in Graph" : "Save as Note",
                                        systemImage: message.isSavedSynthesis ? "checkmark.circle.fill" : "square.and.arrow.down"
                                    )
                                    .font(LuminaTheme.Typography.micro)
                                    .foregroundStyle(message.isSavedSynthesis ? Color.myelinGreen : .white)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .background(
                                        message.isSavedSynthesis
                                            ? AnyShapeStyle(Color.myelinGreen.opacity(0.18))
                                            : AnyShapeStyle(LinearGradient.dendriteViolet),
                                        in: Capsule()
                                    )
                                }
                                .buttonStyle(.plain)
                                .disabled(message.isSavedSynthesis)
                            }
                        }
                    }
                }
            }
        }
    }

    private var composerBar: some View {
        HStack(spacing: 10) {
            Button {
                appState.selectedTab = .capture
            } label: {
                Image(systemName: "mic.fill")
                    .foregroundStyle(Color.dendriteViolet)
                    .frame(width: 38, height: 38)
                    .background(Color.dendriteViolet.opacity(0.15), in: Circle())
            }
            .buttonStyle(.plain)

            TextField("Ask Lumina across your brain...", text: $vm.inputText)
                .font(LuminaTheme.Typography.body)
                .foregroundStyle(Color.thoughtPrimary)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(Color.voidElevated, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(Color.glassStroke, lineWidth: 0.8)
                )
                .onSubmit {
                    vm.send(question: vm.inputText, model: appState.selectedModel, store: store)
                }

            Button {
                luminaImpact(.light)
                vm.send(question: vm.inputText, model: appState.selectedModel, store: store)
            } label: {
                Image(systemName: "arrow.up")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 38, height: 38)
                    .background(
                        vm.inputText.trimmingCharacters(in: .whitespaces).isEmpty
                            ? AnyShapeStyle(Color.thoughtMuted)
                            : AnyShapeStyle(LinearGradient.axonBlue),
                        in: Circle()
                    )
            }
            .buttonStyle(.plain)
            .disabled(vm.inputText.trimmingCharacters(in: .whitespaces).isEmpty || vm.isStreaming)
        }
        .padding(.horizontal)
        .padding(.vertical, 10)
        .background(Color.voidCanvas)
    }
}
