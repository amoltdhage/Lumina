import SwiftUI

struct GlassCard<Content: View>: View {
    var accent: LinearGradient? = nil
    var padding: CGFloat = 16
    var cornerRadius: CGFloat = 20
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Color.voidElevated)
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .fill(Color.glassLight)
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        accent ?? LinearGradient(
                            colors: [Color.glassStroke, Color.glassStroke.opacity(0.4)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: accent == nil ? 0.8 : 1.2
                    )
            )
    }
}

struct NeuralPillButton: View {
    let title: String
    let icon: String
    var gradient: LinearGradient = .axonBlue
    let action: () -> Void

    var body: some View {
        Button {
            luminaImpact(.light)
            action()
        } label: {
            Label(title, systemImage: icon)
                .font(LuminaTheme.Typography.subheadline)
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(gradient, in: Capsule())
        }
        .buttonStyle(.plain)
    }
}

struct NeuralToolbarButton: View {
    let icon: String
    var isActive: Bool = false
    let accessibilityLabel: String
    let action: () -> Void

    var body: some View {
        Button {
            luminaImpact(.light)
            action()
        } label: {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(isActive ? .white : Color.thoughtPrimary)
                .frame(width: 38, height: 38)
                .background(
                    Group {
                        if isActive {
                            Circle().fill(LinearGradient.axonBlue)
                        } else {
                            Circle().fill(Color.glassMedium)
                        }
                    }
                )
                .overlay(
                    Circle().strokeBorder(Color.glassStroke, lineWidth: 0.7)
                )
        }
        .accessibilityLabel(accessibilityLabel)
        .buttonStyle(.plain)
    }
}
