import SwiftUI

struct AudioRecorderSheet: View {
    @StateObject private var engine = AudioEngine()
    let onComplete: (_ title: String, _ transcript: String, _ durationMs: UInt64) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                BioluminescentNodeBadge(kind: .audio, size: 68, isFocused: engine.isRecording)

                Text(engine.isRecording ? "Listening locally (whisper.cpp)..." : "Ready to capture voice note")
                    .font(LuminaTheme.Typography.headline)
                    .foregroundStyle(Color.thoughtPrimary)

                HStack(spacing: 4) {
                    ForEach(Array(engine.waveformLevels.enumerated()), id: \.offset) { _, level in
                        Capsule()
                            .fill(LinearGradient.dendriteViolet)
                            .frame(width: 6, height: 14 + level * 56)
                    }
                }
                .frame(height: 80)
                .animation(.easeInOut(duration: 0.2), value: engine.waveformLevels)

                Button {
                    luminaImpact(.medium)
                    if engine.isRecording {
                        let result = engine.stopRecordingAndTranscribe()
                        onComplete(result.title, result.transcript, result.durationMs)
                        dismiss()
                    } else {
                        engine.startRecording()
                    }
                } label: {
                    Label(
                        engine.isRecording ? "Stop & Transcribe" : "Start Recording",
                        systemImage: engine.isRecording ? "stop.fill" : "mic.fill"
                    )
                    .font(LuminaTheme.Typography.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(
                        engine.isRecording ? LinearGradient.glutamateRed : LinearGradient.dendriteViolet,
                        in: RoundedRectangle(cornerRadius: 16)
                    )
                }
                .buttonStyle(.plain)
            }
            .padding(24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.voidCanvas.ignoresSafeArea())
            .navigationTitle("Voice Capture")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}
