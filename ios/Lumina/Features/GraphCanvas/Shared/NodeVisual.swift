import LuminaKit
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

enum NodeVisual {
    static func radius(for kind: NodeKind) -> CGFloat {
        switch kind {
        case .synthesis, .concept: return 0.22
        case .pdf, .code: return 0.18
        default: return 0.15
        }
    }

    #if canImport(UIKit)
    static func uiColor(for kind: NodeKind) -> UIColor {
        switch kind {
        case .note, .web:
            return UIColor(red: 0.0, green: 0.83, blue: 1.0, alpha: 1.0) // AxonBlue
        case .pdf, .concept:
            return UIColor(red: 0.98, green: 0.75, blue: 0.14, alpha: 1.0) // SynapseGold
        case .code:
            return UIColor(red: 0.13, green: 0.77, blue: 0.37, alpha: 1.0) // MyelinGreen
        case .audio, .person, .synthesis:
            return UIColor(red: 0.66, green: 0.33, blue: 0.97, alpha: 1.0) // DendriteViolet
        }
    }
    #endif
}
