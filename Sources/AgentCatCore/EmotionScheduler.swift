import Foundation

/// A mood the cat can be in for a while, whatever it is doing.
public enum Emotion: String, Sendable, CaseIterable {
    case grumpy, bored, sad, angry
}

/// Now and then puts the cat in a mood for a little while, so it isn't cheerful all the time.
public struct EmotionScheduler {
    static let calm: ClosedRange<TimeInterval> = 90...300
    static let lasting: ClosedRange<TimeInterval> = 20...45
    private var spell: (emotion: Emotion, until: Date)?
    private var nextAt: Date?
    private var last: Emotion?

    public init() {}

    /// The mood the cat is in now, if any.
    public mutating func tick(at now: Date) -> Emotion? {
        if let spell {
            if now < spell.until { return spell.emotion }
            self.spell = nil
            nextAt = now + .random(in: Self.calm)
        }
        guard let due = nextAt else { nextAt = now + .random(in: Self.calm); return nil }
        guard now >= due else { return nil }
        let emotion = Emotion.allCases.filter { $0 != last }.randomElement()!
        last = emotion
        spell = (emotion, now + .random(in: Self.lasting))
        nextAt = nil
        return emotion
    }
}
