import Foundation
import Testing
@testable import AgentCatCore

@Suite struct EmotionSchedulerTests {
    private let t0 = Date(timeIntervalSince1970: 1_000_000)

    /// Runs the scheduler a second at a time and returns each spell as (emotion, start, length).
    private func spells(over seconds: Int) -> [(Emotion, Int, Int)] {
        var s = EmotionScheduler()
        var spells: [(Emotion, Int, Int)] = []
        var current: (Emotion, Int)?
        for second in 0...seconds {
            let now = s.tick(at: t0 + TimeInterval(second))
            if now != current?.0 {
                if let (emotion, start) = current { spells.append((emotion, start, second - start)) }
                current = now.map { ($0, second) }
            }
        }
        return spells
    }

    @Test func calmMostOfTheTimeWithShortSpells() {
        let found = spells(over: 4 * 3600)
        #expect(found.count >= 4 * 3600 / Int(EmotionScheduler.calm.upperBound + EmotionScheduler.lasting.upperBound))
        for (_, _, length) in found {
            #expect(EmotionScheduler.lasting.contains(TimeInterval(length)) || length == Int(EmotionScheduler.lasting.upperBound) + 1)
        }
    }

    @Test func calmBetweenSpellsAndNoRepeats() {
        let found = spells(over: 4 * 3600)
        for (before, after) in zip(found, found.dropFirst()) {
            #expect(after.1 - (before.1 + before.2) >= Int(EmotionScheduler.calm.lowerBound))
            #expect(after.0 != before.0)
        }
    }

    @Test func startsCalm() {
        var s = EmotionScheduler()
        #expect(s.tick(at: t0) == nil)
        #expect(s.tick(at: t0 + EmotionScheduler.calm.lowerBound - 1) == nil)
    }
}
