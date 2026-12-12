import LuminaKit
import SwiftUI
import UniformTypeIdentifiers

/// SCREEN 3: Capture Portal — Multi-modal ingestion (PDF, Audio, Code, Web, Notes) with live stage ring.
struct CaptureView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var store: LuminaStore

    @State private var autoProcess = true
    @State private var isProcessing = false
    @State private var activeStage: IngestStage = .extracting
    @State private var progress: Double = 0.0
    @State private var statusMessage: String = "Select a capture source below"

    @State private var showPDFImporter = false
    @State private var showAudioSheet = false
    @State private var showComposerSheet = false
    @State private var composerKind: NodeKind = .note
    @State private var composerTitle = ""
    @State private var composerBody = ""
    @State private var composerPath = ""

    private let pdfProcessor = PDFProcessor()
    private let codeIndexer = CodeIndexer()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // 4 Capture Tiles
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        captureTile(title: "PDF Scan", subtitle: "PDFKit / pdfium", kind: .pdf) {
                            showPDFImporter = true
                        }
                        captureTile(title: "Audio Record", subtitle: "whisper.cpp local", kind: .audio) {
                            showAudioSheet = true
                        }
                        captureTile(title: "Code Import", subtitle: "tree-sitter AST", kind: .code) {
                            composerKind = .code
                            composerTitle = "GraphLayout Kernel"
                            composerPath = "Shaders/GraphLayout.metal"
                            composerBody = "kernel void force_directed_layout(...) computes 120fps repulsion and attraction forces."
                            showComposerSheet = true
                        }
                        captureTile(title: "Web / Note", subtitle: "Markdown + tags", kind: .web) {
                            composerKind = .note
                            composerTitle = ""
                            composerPath = ""
                            composerBody = ""
                            showComposerSheet = true
                        }
                    }

                    // Processing Pipeline Ring
                    GlassCard(accent: .axonBlue) {
                        HStack(spacing: 18) {
                            ZStack {
                                Circle()
                                    .stroke(Color.glassMedium, lineWidth: 8)
                                    .frame(width: 74, height: 74)

                                Circle()
                                    .trim(from: 0, to: isProcessing ? progress : 1.0)
                                    .stroke(
                                        LinearGradient.axonBlue,
                                        style: StrokeStyle(lineWidth: 8, lineCap: .round)
                                    )
                                    .rotationEffect(.degrees(-90))
                                    .frame(width: 74, height: 74)
                                    .animation(.easeInOut(duration: 0.3), value: progress)

                                Text(isProcessing ? "\(Int(progress * 100))%" : "READY")
                                    .font(LuminaTheme.Typography.micro)
                                    .foregroundStyle(Color.thoughtPrimary)
                            }

                            VStack(alignment: .leading, spacing: 8) {
                                Text("PROCESSING PIPELINE")
                                    .font(LuminaTheme.Typography.micro)
                                    .foregroundStyle(Color.axonBlue)

                                Text(isProcessing ? activeStage.rawValue : statusMessage)
                                    .font(LuminaTheme.Typography.subheadline)
                                    .foregroundStyle(Color.thoughtPrimary)

                                HStack(spacing: 10) {
                                    stageDot("OCR", active: progress >= 0.25)
                                    stageDot("Embed", active: progress >= 0.55)
                                    stageDot("Graph", active: progress >= 0.80)
                                    stageDot("Sync", active: progress >= 1.0)
                                }
                            }
                            Spacer()
                        }
                    }

                    // Recent Captures
                    VStack(alignment: .leading, spacing: 10) {
                        Text("RECENT CAPTURES")
                            .font(LuminaTheme.Typography.micro)
                            .foregroundStyle(Color.thoughtMuted)

                        ForEach(store.nodes.prefix(6)) { node in
                            Button {
                                luminaImpact(.light)
                                appState.focusInGraph(node)
                            } label: {
                                GlassCard(padding: 12, cornerRadius: 16) {
                                    HStack(spacing: 12) {
                                        BioluminescentNodeBadge(kind: node.kind, size: 36)
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(node.title)
                                                .font(LuminaTheme.Typography.subheadline)
                                                .foregroundStyle(Color.thoughtPrimary)
                                                .lineLimit(1)
                                            Text(node.updatedAt, style: .relative)
                                                .font(LuminaTheme.Typography.micro)
                                                .foregroundStyle(Color.thoughtSecondary)
                                        }
                                        Spacer()
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(Color.myelinGreen)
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
            .navigationTitle("Capture Portal")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Toggle("Auto", isOn: $autoProcess)
                        .toggleStyle(.button)
                        .font(LuminaTheme.Typography.micro)
                }
            }
            .fileImporter(
                isPresented: $showPDFImporter,
                allowedContentTypes: [.pdf, .plainText],
                allowsMultipleSelection: false
            ) { result in
                if case .success(let urls) = result, let url = urls.first {
                    let accessed = url.startAccessingSecurityScopedResource()
                    defer { if accessed { url.stopAccessingSecurityScopedResource() } }
                    let extracted = pdfProcessor.extract(from: url)
                    runIngestion(
                        kind: .pdf,
                        title: extracted.title,
                        content: extracted.body,
                        metadata: NodeMetadata(
                            sourcePath: url.lastPathComponent,
                            pageRange: extracted.pageRange,
                            tags: ["pdf", "imported"]
                        )
                    )
                }
            }
            .sheet(isPresented: $showAudioSheet) {
                AudioRecorderSheet { title, transcript, durationMs in
                    runIngestion(
                        kind: .audio,
                        title: title,
                        content: transcript,
                        metadata: NodeMetadata(durationMs: durationMs, tags: ["audio", "whisper"])
                    )
                }
            }
            .sheet(isPresented: $showComposerSheet) {
                composerSheet
            }
        }
    }

    private func captureTile(title: String, subtitle: String, kind: NodeKind, action: @escaping () -> Void) -> some View {
        Button {
            luminaImpact(.light)
            action()
        } label: {
            GlassCard(accent: LuminaTheme.gradient(for: kind), padding: 14, cornerRadius: 20) {
                VStack(alignment: .leading, spacing: 10) {
                    BioluminescentNodeBadge(kind: kind, size: 40)
                    Text(title)
                        .font(LuminaTheme.Typography.headline)
                        .foregroundStyle(Color.thoughtPrimary)
                    Text(subtitle)
                        .font(LuminaTheme.Typography.micro)
                        .foregroundStyle(Color.thoughtSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .buttonStyle(.plain)
    }

    private func stageDot(_ label: String, active: Bool) -> some View {
        HStack(spacing: 4) {
            Circle()
                .fill(active ? Color.myelinGreen : Color.thoughtMuted)
                .frame(width: 7, height: 7)
            Text(label)
                .font(LuminaTheme.Typography.micro)
                .foregroundStyle(active ? Color.thoughtPrimary : Color.thoughtSecondary)
        }
    }

    private var composerSheet: some View {
        NavigationStack {
            Form {
                Section("Node Type") {
                    Picker("Kind", selection: $composerKind) {
                        Text("Note").tag(NodeKind.note)
                        Text("Code").tag(NodeKind.code)
                        Text("Web Clip").tag(NodeKind.web)
                        Text("Concept").tag(NodeKind.concept)
                    }
                    .pickerStyle(.segmented)
                }

                Section("Content") {
                    TextField("Title", text: $composerTitle)
                    if composerKind == .code || composerKind == .web {
                        TextField(composerKind == .code ? "File path (e.g. core/src/lib.rs)" : "URL", text: $composerPath)
                    }
                    TextEditor(text: $composerBody)
                        .frame(minHeight: 140)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.voidCanvas.ignoresSafeArea())
            .navigationTitle("New Knowledge Node")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { showComposerSheet = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Ingest") {
                        let title = composerTitle.isEmpty ? "Untitled Thought" : composerTitle
                        let body = composerBody.isEmpty ? title : composerBody
                        let lang = composerKind == .code ? codeIndexer.detectLanguage(for: composerPath) : nil
                        let metadata = NodeMetadata(
                            sourcePath: composerPath.isEmpty ? nil : composerPath,
                            language: lang,
                            tags: [composerKind.displayName.lowercased()]
                        )
                        showComposerSheet = false
                        runIngestion(kind: composerKind, title: title, content: body, metadata: metadata)
                    }
                }
            }
        }
    }

    private func runIngestion(kind: NodeKind, title: String, content: String, metadata: NodeMetadata) {
        isProcessing = true
        progress = 0.15
        activeStage = .extracting

        Task {
            let steps: [(IngestStage, Double)] = [
                (.extracting, 0.25),
                (.chunking, 0.45),
                (.embedding, 0.72),
                (.graphing, 0.90),
                (.syncing, 1.0)
            ]
            for (stage, value) in steps {
                activeStage = stage
                progress = value
                try? await Task.sleep(nanoseconds: 220_000_000)
            }
            let created = store.ingest(kind: kind, title: title, content: content, metadata: metadata)
            activeStage = .complete
            statusMessage = "Indexed \"\(created.title)\" into neural graph"
            isProcessing = false
        }
    }
}
