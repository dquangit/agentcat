import Foundation

/// Counts quick clicks on the cat, which puts up with only so many, and only so many times.
public struct Temper {
    public enum Response: Sendable { case none, scratch, runAway }

    static let patience = 5
    static let window: TimeInterval = 2.5
    /// After this many scratches, the next click drives the cat away.
    static let warnings = 3
    /// Left alone this long, the cat forgets it was ever cross.
    static let forgives: TimeInterval = 30
    private var clicks: [Date] = []
    private var last = Date.distantPast
    private var scratches = 0

    public init() {}

    /// What the cat does about this click. Leave out clicks while it is already doing it.
    public mutating func click(at now: Date) -> Response {
        if now.timeIntervalSince(last) >= Self.forgives { scratches = 0 }
        last = now
        if scratches >= Self.warnings {
            self = Temper()
            return .runAway
        }
        clicks = clicks.filter { now.timeIntervalSince($0) < Self.window } + [now]
        guard clicks.count >= Self.patience else { return .none }
        clicks = []
        scratches += 1
        return .scratch
    }
}
