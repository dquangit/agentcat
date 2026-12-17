import Foundation

public enum IdleAction: String, Sendable, CaseIterable {
    case stretch, groom, butterfly, yarn, lookAround, box, eat, bug, climb, zoomies, lieDown

    public var duration: TimeInterval {
        switch self {
        case .stretch: 8.4
        case .groom: 7
        case .butterfly: 9
        case .yarn: 8
        case .lookAround: 5
        case .box: 8.5
        case .eat: 8
        case .bug: 9
        case .climb: 10
        case .zoomies: 7
        case .lieDown: 9
        }
    }
}

/// Picks a random thing for the sleeping cat to do every few minutes.
public struct IdleScheduler {
    static let wait: ClosedRange<TimeInterval> = 120...300
    private var nextAt: Date?
    private var last: IdleAction?

    public init() {}

    public mutating func tick(at now: Date, sleeping: Bool) -> IdleAction? {
        guard sleeping else { nextAt = nil; return nil }
        guard let due = nextAt else { nextAt = now + .random(in: Self.wait); return nil }
        guard now >= due else { return nil }
        return pick()
    }

    /// Chooses an action right away, e.g. when the cat is clicked.
    public mutating func pick() -> IdleAction {
        let action = IdleAction.allCases.filter { $0 != last }.randomElement()!
        last = action
        nextAt = nil
        return action
    }
}
