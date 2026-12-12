import SwiftUI
#if os(iOS)
import UIKit
#endif

extension View {
    func luminaImpact(_ style: LuminaHapticStyle = .light) {
        #if os(iOS)
        let generator: UIImpactFeedbackGenerator
        switch style {
        case .light: generator = UIImpactFeedbackGenerator(style: .light)
        case .medium: generator = UIImpactFeedbackGenerator(style: .medium)
        case .heavy: generator = UIImpactFeedbackGenerator(style: .heavy)
        case .selection:
            let sel = UISelectionFeedbackGenerator()
            sel.selectionChanged()
            return
        }
        generator.impactOccurred()
        #endif
    }
}

enum LuminaHapticStyle {
    case light
    case medium
    case heavy
    case selection
}
