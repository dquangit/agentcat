import AgentCatCore
import Foundation
import Observation

/// Plays acts, blending from whatever was on screen when the act changed.
@MainActor @Observable
final class CatAnimator {
    private static let blend: TimeInterval = 0.35

    private(set) var act = Act.mood(.sleeping)
    @ObservationIgnored private var startedAt = Date.now - 1
    @ObservationIgnored private var previous = Poses.pose(for: .mood(.sleeping), at: 0)

    func play(_ next: Act, at now: Date = .now) {
        guard next != act else { return }
        previous = pose(at: now)
        startedAt = now
        act = next
    }

    func elapsed(at now: Date) -> Double { max(0, now.timeIntervalSince(startedAt)) }

    func pose(at now: Date) -> CatPose {
        let t = elapsed(at: now)
        let x = min(1, t / Self.blend)
        return CatPose.mix(previous, Poses.pose(for: act, at: t), x * x * (3 - 2 * x))
    }

    /// Sleeping is slow, so it needs fewer frames.
    var frameInterval: Double { act == .mood(.sleeping) ? 1 / 12 : 1 / 30 }
}
