import SwiftUI

struct AuraPulseModifier: ViewModifier {
    let color: Color
    let active: Bool
    @State private var pulse = false

    func body(content: Content) -> some View {
        content
            .shadow(
                color: active ? color.opacity(pulse ? 0.55 : 0.25) : .clear,
                radius: active ? (pulse ? 18 : 8) : 0
            )
            .onAppear {
                guard active else { return }
                withAnimation(LuminaTheme.Motion.auraLoop) {
                    pulse = true
                }
            }
    }
}

extension View {
    func bioluminescentAura(_ color: Color, active: Bool = true) -> some View {
        modifier(AuraPulseModifier(color: color, active: active))
    }
}
