import AgentCatCore
import Foundation
import Observation

/// Plays acts, blending from whatever was on screen when the act changed.
@MainActor @Observable
final class CatAnimator {
    private static let blend: TimeInterval = 0.35

    private(set) var act = Act.mood(.sleeping)
    @ObservationIgnored private let born = Date.now
    @ObservationIgnored private var startedAt = Date.now - 10
    @ObservationIgnored private var offset = 0.0
    @ObservationIgnored private var pokedAt = Date.distantPast
    /// Set when the user has asked macOS to reduce motion: each act becomes a still picture.
    var still = false
    @ObservationIgnored private var previous = Poses.pose(for: .mood(.sleeping), at: 0)

    func play(_ next: Act, at now: Date = .now) {
        guard next != act else { return }
        previous = pose(at: now)
        startedAt = now
        offset = Poses.randomStart(for: next)
        act = next
    }

    /// A little hop, for clicks while the cat is busy.
    func poke(at now: Date = .now) { pokedAt = now }

    /// Runs continuously across acts, so steam, bubbles and "z"s don't jump.
    func clock(at now: Date) -> Double { still ? 0.8 : now.timeIntervalSince(born) }

    func pose(at now: Date) -> CatPose {
        if still { return Poses.pose(for: act, at: 0.8) }
        let t = max(0, now.timeIntervalSince(startedAt))
        var target = Poses.pose(for: act, at: t + offset)
        if act != .mood(.sleeping), t < 1.2 { // land in the new pose with a springy wobble
            target.stretch += CGFloat(exp(-5 * t) * sin(t * 15)) * 0.1
        }
        let poke = now.timeIntervalSince(pokedAt)
        if poke < 0.6 {
            target.lift += sin(poke / 0.6 * .pi) * 14
            target.stretch += CGFloat(sin(poke / 0.3 * .pi)) * 0.06
        }
        return CatPose.mix(previous, target, Poses.ease(t / Self.blend))
    }

    /// Sleeping is slow, so it needs fewer frames.
    var frameInterval: Double { still ? 1 : act == .mood(.sleeping) ? 1 / 12 : 1 / 30 }
}
