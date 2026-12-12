import LuminaKit
import SwiftUI

// MARK: - Bioluminescent Neural Aesthetic Color Tokens

extension Color {
    // Void Canvas
    static let voidCanvas = Color("Void", bundle: .main)
    static let voidElevated = Color("VoidElevated", bundle: .main)
    static let voidHighlight = Color("VoidHighlight", bundle: .main)

    // Neural Accents
    static let axonBlue = Color("AxonBlue", bundle: .main)
    static let axonBlueEnd = Color("AxonBlueEnd", bundle: .main)
    static let dendriteViolet = Color("DendriteViolet", bundle: .main)
    static let dendriteVioletEnd = Color("DendriteVioletEnd", bundle: .main)
    static let synapseGold = Color("SynapseGold", bundle: .main)
    static let synapseGoldEnd = Color("SynapseGoldEnd", bundle: .main)
    static let myelinGreen = Color("MyelinGreen", bundle: .main)
    static let myelinGreenEnd = Color("MyelinGreenEnd", bundle: .main)
    static let glutamateRed = Color("GlutamateRed", bundle: .main)
    static let glutamateRedEnd = Color("GlutamateRedEnd", bundle: .main)

    // Semantic Text
    static let thoughtPrimary = Color("ThoughtPrimary", bundle: .main)
    static let thoughtSecondary = Color("ThoughtSecondary", bundle: .main)
    static let thoughtMuted = Color("ThoughtMuted", bundle: .main)

    // Glassmorphism (adaptive luminance across Void Dark & Neural Light)
    static let glassLight = Color.primary.opacity(0.06)
    static let glassMedium = Color.primary.opacity(0.11)
    static let glassHeavy = Color.primary.opacity(0.16)
    static let glassStroke = Color.primary.opacity(0.12)
}

extension LinearGradient {
    static let axonBlue = LinearGradient(
        colors: [.axonBlue, .axonBlueEnd],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let dendriteViolet = LinearGradient(
        colors: [.dendriteViolet, .dendriteVioletEnd],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let synapseGold = LinearGradient(
        colors: [.synapseGold, .synapseGoldEnd],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let myelinGreen = LinearGradient(
        colors: [.myelinGreen, .myelinGreenEnd],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let glutamateRed = LinearGradient(
        colors: [.glutamateRed, .glutamateRedEnd],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let neuralEdge = LinearGradient(
        colors: [.axonBlue, .dendriteViolet],
        startPoint: .leading,
        endPoint: .trailing
    )
}

// MARK: - Cognitive Typography & Motion Vocabulary

enum LuminaTheme {
    enum Typography {
        static let display = Font.system(size: 44, weight: .bold, design: .rounded)
        static let title = Font.system(size: 28, weight: .semibold, design: .default)
        static let headline = Font.system(size: 20, weight: .semibold, design: .default)
        static let body = Font.system(size: 16, weight: .regular, design: .default)
        static let subheadline = Font.system(size: 14, weight: .medium, design: .default)
        static let caption = Font.system(size: 13, weight: .medium, design: .monospaced)
        static let micro = Font.system(size: 11, weight: .regular, design: .monospaced)
    }

    enum Motion {
        static let nodeFocus = Animation.spring(response: 0.28, dampingFraction: 0.7)
        static let panelSlide = Animation.spring(response: 0.34, dampingFraction: 0.8)
        static let edgePulse = Animation.linear(duration: 0.6)
        static let auraLoop = Animation.easeInOut(duration: 2.2).repeatForever(autoreverses: true)
        static let ingestSpin = Animation.linear(duration: 1.8).repeatForever(autoreverses: false)
    }

    static func gradient(for kind: NodeKind) -> LinearGradient {
        switch kind {
        case .note, .web:
            return .axonBlue
        case .pdf, .concept:
            return .synapseGold
        case .code:
            return .myelinGreen
        case .audio, .person, .synthesis:
            return .dendriteViolet
        }
    }

    static func accentColor(for kind: NodeKind) -> Color {
        switch kind {
        case .note, .web:
            return .axonBlue
        case .pdf, .concept:
            return .synapseGoldEnd
        case .code:
            return .myelinGreen
        case .audio, .person, .synthesis:
            return .dendriteViolet
        }
    }
}

enum LuminaAppearance: String, CaseIterable, Identifiable {
    case voidDark
    case system
    case neuralLight

    var id: String { rawValue }

    var label: String {
        switch self {
        case .voidDark: return "Void OLED"
        case .system: return "System"
        case .neuralLight: return "Neural Light"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .voidDark: return .dark
        case .system: return nil
        case .neuralLight: return .light
        }
    }
}
