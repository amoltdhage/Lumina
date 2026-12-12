import Foundation
import LuminaKit

@MainActor
final class TemporalViewModel: ObservableObject {
    @Published var timelineProgress: Double = 1.0
    @Published var isPlayingEvolution = false
    @Published var showBranchSheet = false
    @Published var newBranchName = ""

    private var playbackTask: Task<Void, Never>?

    func selectedDate(for nodes: [ThoughtNode]) -> Date {
        guard let earliest = nodes.map(\.createdAt).min(),
              let latest = nodes.map(\.createdAt).max()
        else {
            return Date()
        }
        let span = max(latest.timeIntervalSince(earliest), 1)
        return earliest.addingTimeInterval(span * timelineProgress)
    }

    func togglePlayback() {
        if isPlayingEvolution {
            stopPlayback()
            return
        }
        isPlayingEvolution = true
        if timelineProgress >= 0.99 {
            timelineProgress = 0.05
        }
        playbackTask = Task {
            while isPlayingEvolution && timelineProgress < 1.0 {
                timelineProgress = min(1.0, timelineProgress + 0.04)
                try? await Task.sleep(nanoseconds: 140_000_000)
            }
            isPlayingEvolution = false
        }
    }

    func stopPlayback() {
        isPlayingEvolution = false
        playbackTask?.cancel()
        playbackTask = nil
    }
}
