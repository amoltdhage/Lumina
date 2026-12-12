import LuminaKit
import SwiftUI

/// Renders the 4-layer Bioluminescent Node Anatomy: Glow Aura -> Glass Shell -> Semantic Core Icon -> Optional Label.
struct BioluminescentNodeBadge: View {
    let kind: NodeKind
    var size: CGFloat = 44
    var isFocused: Bool = false

    var body: some View {
        let accent = LuminaTheme.accentColor(for: kind)
        ZStack {
            // Layer 1: Glow Aura
            Circle()
                .fill(
                    RadialGradient(
                        colors: [accent.opacity(isFocused ? 0.52 : 0.28), accent.opacity(0)],
                        center: .center,
                        startRadius: size * 0.15,
                        endRadius: size * 0.78
                    )
                )
                .frame(width: size * 1.45, height: size * 1.45)

            // Layer 2: Glassmorphism Shell
            Circle()
                .fill(Color.voidHighlight)
                .overlay(
                    Circle()
                        .fill(LuminaTheme.gradient(for: kind).opacity(0.24))
                )
                .overlay(
                    Circle()
                        .strokeBorder(
                            LinearGradient(
                                colors: [accent.opacity(0.9), Color.glassStroke],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: isFocused ? 1.8 : 1.0
                        )
                )
                .frame(width: size, height: size)

            // Layer 3: Semantic Core Icon
            Image(systemName: kind.symbolName)
                .font(.system(size: size * 0.42, weight: .semibold))
                .foregroundStyle(LuminaTheme.gradient(for: kind))
        }
        .scaleEffect(isFocused ? 1.12 : 1.0)
        .animation(LuminaTheme.Motion.nodeFocus, value: isFocused)
    }
}
