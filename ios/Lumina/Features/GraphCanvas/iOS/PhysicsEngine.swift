#if os(iOS)
import Foundation
import LuminaKit
import QuartzCore

@MainActor
final class PhysicsEngine {
    private var displayLink: CADisplayLink?
    private var onTick: (() -> Void)?

    func start(onTick: @escaping () -> Void) {
        stop()
        self.onTick = onTick
        let link = CADisplayLink(target: self, selector: #selector(handleFrame))
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
        link.add(to: .main, forMode: .common)
        self.displayLink = link
    }

    func stop() {
        displayLink?.invalidate()
        displayLink = nil
        onTick = nil
    }

    @objc private func handleFrame() {
        onTick?()
    }
}
#endif
