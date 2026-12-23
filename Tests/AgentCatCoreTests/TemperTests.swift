import Foundation
import Testing
@testable import AgentCatCore

@Suite struct TemperTests {
    private let t0 = Date(timeIntervalSince1970: 1_000_000)

    /// The clicks the cat reacts to, counted from 1, when clicked every `gap` seconds.
    private func reactions(clicks: Int, every gap: TimeInterval) -> [Int: Temper.Response] {
        var temper = Temper()
        var found: [Int: Temper.Response] = [:]
        for i in 1...clicks {
            let response = temper.click(at: t0 + Double(i) * gap)
            if response != .none { found[i] = response }
        }
        return found
    }

    @Test func scratchesOnTheFifthQuickClick() {
        #expect(reactions(clicks: 5, every: 0.2) == [5: .scratch])
        #expect(reactions(clicks: 5, every: 0.5) == [5: .scratch])
    }

    @Test func putsUpWithSlowClicks() {
        #expect(reactions(clicks: 40, every: 0.8).isEmpty)
    }

    @Test func runsAwayAtTheNextClickAfterThreeScratchesThenStartsOver() {
        #expect(reactions(clicks: 21, every: 0.2) == [5: .scratch, 10: .scratch, 15: .scratch, 16: .runAway, 21: .scratch])
    }

    @Test func forgetsOldClicks() {
        var temper = Temper()
        let times = [0, 0.2, 0.4, 0.6, 10, 10.2, 10.4, 10.6, 10.8]
        #expect(times.filter { temper.click(at: t0 + $0) != .none } == [10.8])
    }

    @Test(arguments: [(29.0, Temper.Response.runAway), (31, .none)])
    func forgivesWhenLeftAlone(pause: TimeInterval, next: Temper.Response) {
        var temper = Temper()
        for i in 0..<15 { _ = temper.click(at: t0 + Double(i) * 0.2) }
        #expect(temper.click(at: t0 + 14 * 0.2 + pause) == next)
    }
}
