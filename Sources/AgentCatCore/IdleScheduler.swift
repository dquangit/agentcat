import Foundation

public enum IdleAction: String, Sendable, CaseIterable {
    case stretch, groom, butterfly, yarn, lookAround, box, eat, climb, zoomies, lieDown, scratch, coffee

    public var duration: TimeInterval {
        switch self {
        case .stretch: 8.4
        case .groom: 7
        case .butterfly: 9
        case .yarn: 8
        case .lookAround: 5
        case .box: 8.5
        case .eat: 8
        case .climb: 10
        case .zoomies: 7
        case .lieDown: 9
        case .scratch: 8.5
        case .coffee: 15.5
        }
    }
}

/// Picks a random thing for the sleeping cat to do every few minutes. Actions are dealt from a shuffled deck,
/// so each comes up once before any comes up again.
public struct IdleScheduler {
    static let wait: ClosedRange<TimeInterval> = 60...180
    private var nextAt: Date?
    private var last: IdleAction?
    private var deck: [IdleAction] = []

    public init() {}

    public mutating func tick(at now: Date, sleeping: Bool) -> IdleAction? {
        guard sleeping else { nextAt = nil; return nil }
        guard let due = nextAt else { nextAt = now + .random(in: Self.wait); return nil }
        guard now >= due else { return nil }
        return pick()
    }

    private mutating func pick() -> IdleAction {
        if deck.isEmpty {
            deck = IdleAction.allCases.shuffled()
            if deck.last == last { deck.swapAt(0, deck.count - 1) } // not twice in a row across two decks
        }
        let action = deck.removeLast()
        last = action
        nextAt = nil
        return action
    }
}
