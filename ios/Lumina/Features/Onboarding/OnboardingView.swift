import LuminaKit
import SwiftUI

struct OnboardingView: View {
    let onComplete: () -> Void

    @State private var currentPage = 0
    @State private var pulse = false

    private let slides: [(title: String, subtitle: String, detail: String, kind: NodeKind, gradient: LinearGradient)] = [
        (
            "Spatial Second Brain",
            "Every note, PDF, voice memo, and file lives inside a 3D neural network.",
            "Powered by Metal force-directed physics at 120Hz on iOS and native RealityKit Volumes on Apple Vision Pro.",
            .synthesis,
            .axonBlue
        ),
        (
            "Local RAG with Citations",
            "Ask complex questions across your brain with zero cloud dependency.",
            "Hybrid 384-dim Cosine + SQLite FTS5 BM25 retrieval grounds Gemma 2B & Phi-3 answers with verifiable source cards.",
            .pdf,
            .dendriteViolet
        ),
        (
            "Time Travel & CRDT Mesh",
            "Scrub through how your ideas evolved and sync seamlessly across devices.",
            "Git-like knowledge branching in Temporal Lobe and conflict-free Lamport Vector Clock sync in Corpus Callosum.",
            .concept,
            .myelinGreen
        )
    ]

    var body: some View {
        ZStack {
            Color.voidCanvas.ignoresSafeArea()

            RadialGradient(
                colors: [
                    Color.axonBlue.opacity(pulse ? 0.22 : 0.12),
                    Color.dendriteViolet.opacity(0.10),
                    Color.clear
                ],
                center: .top,
                startRadius: 20,
                endRadius: 420
            )
            .ignoresSafeArea()

            VStack(spacing: 24) {
                HStack {
                    Text("LUMINA")
                        .font(LuminaTheme.Typography.caption)
                        .tracking(3)
                        .foregroundStyle(Color.axonBlue)
                    Spacer()
                    Button("Skip") {
                        luminaImpact(.light)
                        onComplete()
                    }
                    .font(LuminaTheme.Typography.subheadline)
                    .foregroundStyle(Color.thoughtSecondary)
                }
                .padding(.horizontal, 24)
                .padding(.top, 16)

                TabView(selection: $currentPage) {
                    ForEach(Array(slides.enumerated()), id: \.offset) { index, slide in
                        VStack(spacing: 26) {
                            Spacer()

                            ZStack {
                                Circle()
                                    .stroke(slide.gradient.opacity(0.28), lineWidth: 1.5)
                                    .frame(width: 158, height: 158)
                                    .scaleEffect(pulse ? 1.08 : 0.94)

                                BioluminescentNodeBadge(kind: slide.kind, size: 84, isFocused: true)
                            }
                            .animation(LuminaTheme.Motion.auraLoop, value: pulse)

                            VStack(spacing: 12) {
                                Text(slide.title)
                                    .font(LuminaTheme.Typography.title)
                                    .foregroundStyle(Color.thoughtPrimary)
                                    .multilineTextAlignment(.center)

                                Text(slide.subtitle)
                                    .font(LuminaTheme.Typography.headline)
                                    .foregroundStyle(slide.gradient)
                                    .multilineTextAlignment(.center)

                                Text(slide.detail)
                                    .font(LuminaTheme.Typography.subheadline)
                                    .foregroundStyle(Color.thoughtSecondary)
                                    .multilineTextAlignment(.center)
                                    .padding(.horizontal, 12)
                            }
                            .padding(.horizontal, 20)

                            Spacer()
                        }
                        .tag(index)
                    }
                }
                #if os(iOS)
                .tabViewStyle(.page(indexDisplayMode: .always))
                #endif

                Button {
                    luminaImpact(.medium)
                    if currentPage < slides.count - 1 {
                        withAnimation(LuminaTheme.Motion.panelSlide) {
                            currentPage += 1
                        }
                    } else {
                        onComplete()
                    }
                } label: {
                    Text(currentPage < slides.count - 1 ? "Continue" : "Enter Neural Nexus")
                        .font(LuminaTheme.Typography.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(slides[currentPage].gradient, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 24)
                .padding(.bottom, 28)
            }
        }
        .onAppear {
            pulse = true
        }
    }
}
