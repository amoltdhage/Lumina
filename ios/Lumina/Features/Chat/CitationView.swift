import LuminaKit
import SwiftUI

struct CitationView: View {
    let citation: Citation
    let onOpenNode: () -> Void
    let onLinkNode: () -> Void

    var body: some View {
        GlassCard(accent: LuminaTheme.gradient(for: citation.kind), padding: 12, cornerRadius: 16) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 10) {
                    BioluminescentNodeBadge(kind: citation.kind, size: 32)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(citation.title)
                            .font(LuminaTheme.Typography.subheadline)
                            .foregroundStyle(Color.thoughtPrimary)
                            .lineLimit(1)

                        Text(citation.sourceBadge)
                            .font(LuminaTheme.Typography.micro)
                            .foregroundStyle(LuminaTheme.accentColor(for: citation.kind))
                    }

                    Spacer()

                    Text(String(format: "%.0f%%", min(max(citation.relevance * 100, 12), 99)))
                        .font(LuminaTheme.Typography.micro)
                        .foregroundStyle(Color.axonBlue)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.axonBlue.opacity(0.14), in: Capsule())
                }

                Text("→ \(citation.excerpt)")
                    .font(LuminaTheme.Typography.caption)
                    .foregroundStyle(Color.thoughtSecondary)
                    .lineLimit(2)

                HStack(spacing: 10) {
                    Button(action: onOpenNode) {
                        Label("Open in Graph", systemImage: "arrow.up.right")
                            .font(LuminaTheme.Typography.micro)
                            .foregroundStyle(Color.thoughtPrimary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color.glassMedium, in: Capsule())
                    }
                    .buttonStyle(.plain)

                    Button(action: onLinkNode) {
                        Label("Create Link", systemImage: "link")
                            .font(LuminaTheme.Typography.micro)
                            .foregroundStyle(Color.axonBlue)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color.axonBlue.opacity(0.14), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}
