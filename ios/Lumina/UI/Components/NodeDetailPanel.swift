import LuminaKit
import SwiftUI

struct NodeDetailPanel: View {
    let node: ThoughtNode
    let neighborCount: Int
    let avgWeight: Float
    let onAskAI: () -> Void
    let onLink: () -> Void
    let onDismiss: () -> Void

    @State private var showFullReader = false

    var body: some View {
        GlassCard(accent: LuminaTheme.gradient(for: node.kind), padding: 16, cornerRadius: 24) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    BioluminescentNodeBadge(kind: node.kind, size: 42, isFocused: true)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(node.title)
                            .font(LuminaTheme.Typography.headline)
                            .foregroundStyle(Color.thoughtPrimary)
                            .lineLimit(2)

                        HStack(spacing: 8) {
                            Text(node.kind.displayName.uppercased())
                                .font(LuminaTheme.Typography.micro)
                                .foregroundStyle(LuminaTheme.accentColor(for: node.kind))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(LuminaTheme.accentColor(for: node.kind).opacity(0.14), in: Capsule())

                            Text(node.updatedAt, style: .relative)
                                .font(LuminaTheme.Typography.micro)
                                .foregroundStyle(Color.thoughtSecondary)
                        }
                    }

                    Spacer()

                    Button(action: onDismiss) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title3)
                            .foregroundStyle(Color.thoughtSecondary)
                    }
                    .buttonStyle(.plain)
                }

                Text(node.content)
                    .font(LuminaTheme.Typography.subheadline)
                    .foregroundStyle(Color.thoughtSecondary)
                    .lineLimit(3)

                HStack(spacing: 16) {
                    Label("\(neighborCount) connections", systemImage: "point.3.connected.trianglepath.dotted")
                        .font(LuminaTheme.Typography.caption)
                        .foregroundStyle(Color.thoughtPrimary)

                    Label(String(format: "Strength %.2f", avgWeight), systemImage: "waveform.path.ecg")
                        .font(LuminaTheme.Typography.caption)
                        .foregroundStyle(Color.axonBlue)
                }

                if !node.metadata.tags.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(node.metadata.tags, id: \.self) { tag in
                                Text("#\(tag)")
                                    .font(LuminaTheme.Typography.micro)
                                    .foregroundStyle(Color.thoughtSecondary)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Color.glassLight, in: Capsule())
                            }
                        }
                    }
                }

                HStack(spacing: 10) {
                    Button {
                        luminaImpact(.light)
                        showFullReader = true
                    } label: {
                        Label("Open", systemImage: "arrow.up.right.square")
                            .font(LuminaTheme.Typography.subheadline)
                            .foregroundStyle(Color.thoughtPrimary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9)
                            .background(Color.glassMedium, in: RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)

                    Button {
                        luminaImpact(.medium)
                        onAskAI()
                    } label: {
                        Label("Ask AI", systemImage: "sparkles")
                            .font(LuminaTheme.Typography.subheadline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9)
                            .background(LinearGradient.dendriteViolet, in: RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)

                    Button {
                        luminaImpact(.light)
                        onLink()
                    } label: {
                        Label("Link", systemImage: "link")
                            .font(LuminaTheme.Typography.subheadline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9)
                            .background(LinearGradient.axonBlue, in: RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .sheet(isPresented: $showFullReader) {
            NodeFullReaderSheet(node: node, onDismissParent: onDismiss)
        }
    }
}

struct NodeFullReaderSheet: View {
    let node: ThoughtNode
    var onDismissParent: (() -> Void)? = nil

    @EnvironmentObject private var store: LuminaStore
    @Environment(\.dismiss) private var dismiss

    @State private var isEditing = false
    @State private var editedTitle = ""
    @State private var editedContent = ""
    @State private var editedTags = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack(spacing: 14) {
                        BioluminescentNodeBadge(kind: node.kind, size: 52, isFocused: true)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(node.kind.displayName)
                                .font(LuminaTheme.Typography.caption)
                                .foregroundStyle(LuminaTheme.accentColor(for: node.kind))
                            if isEditing {
                                TextField("Title", text: $editedTitle)
                                    .font(LuminaTheme.Typography.headline)
                                    .textFieldStyle(.roundedBorder)
                            } else {
                                Text(node.title)
                                    .font(LuminaTheme.Typography.title)
                                    .foregroundStyle(Color.thoughtPrimary)
                            }
                        }
                    }

                    if let path = node.metadata.sourcePath {
                        Label(path, systemImage: "doc.text.magnifyingglass")
                            .font(LuminaTheme.Typography.caption)
                            .foregroundStyle(Color.axonBlue)
                    }

                    GlassCard {
                        if isEditing {
                            VStack(alignment: .leading, spacing: 10) {
                                TextEditor(text: $editedContent)
                                    .frame(minHeight: 160)
                                TextField("Comma-separated tags", text: $editedTags)
                                    .font(LuminaTheme.Typography.caption)
                                    .textFieldStyle(.roundedBorder)
                            }
                        } else {
                            Text(node.content)
                                .font(LuminaTheme.Typography.body)
                                .foregroundStyle(Color.thoughtPrimary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }

                    GlassCard {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("ON-DEVICE METADATA")
                                .font(LuminaTheme.Typography.micro)
                                .foregroundStyle(Color.thoughtMuted)
                            Text("Node ID: \(node.id)")
                                .font(LuminaTheme.Typography.micro)
                                .foregroundStyle(Color.thoughtSecondary)
                            Text("Embedding: 384-dim L2 normalized (bge-small)")
                                .font(LuminaTheme.Typography.micro)
                                .foregroundStyle(Color.thoughtSecondary)
                            Text("CRDT Version: v\(node.version) · Branch: \(node.branchId)")
                                .font(LuminaTheme.Typography.micro)
                                .foregroundStyle(Color.thoughtSecondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    Button(role: .destructive) {
                        luminaImpact(.heavy)
                        store.deleteNode(id: node.id)
                        dismiss()
                        onDismissParent?()
                    } label: {
                        Label("Delete Node from Graph", systemImage: "trash")
                            .font(LuminaTheme.Typography.subheadline)
                            .foregroundStyle(Color.glutamateRed)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.glutamateRed.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                }
                .padding()
            }
            .background(Color.voidCanvas.ignoresSafeArea())
            .navigationTitle("Thought Node")
            .onAppear {
                editedTitle = node.title
                editedContent = node.content
                editedTags = node.metadata.tags.joined(separator: ", ")
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(isEditing ? "Save" : "Edit") {
                        if isEditing {
                            let parsedTags = editedTags
                                .split(separator: ",")
                                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                                .filter { !$0.isEmpty }
                            store.updateNode(id: node.id, title: editedTitle, content: editedContent, tags: parsedTags)
                        }
                        isEditing.toggle()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
