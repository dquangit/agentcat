import Foundation

/// What the cat is showing.
public enum Mood: String, Sendable, CaseIterable {
    case sleeping, thinking, reading, coding, testing, needsYou, done

    init(_ activity: Activity) {
        switch activity {
        case .thinking: self = .thinking
        case .reading: self = .reading
        case .coding: self = .coding
        case .testing: self = .testing
        }
    }

    public var isWorking: Bool { [.thinking, .reading, .coding, .testing].contains(self) }
}

public struct SessionSummary: Equatable, Sendable, Identifiable {
    public var id: String
    public var agent: Agent
    public var project: String
    public var mood: Mood
}

public struct Display: Equatable, Sendable {
    public var mood: Mood
    public var session: SessionSummary?
    /// Sessions that are working or waiting for the user.
    public var activeCount: Int

    public init(mood: Mood, session: SessionSummary?, activeCount: Int) {
        self.mood = mood
        self.session = session
        self.activeCount = activeCount
    }
}

struct Session {
    struct Attention {
        var visibleFrom: Date
        var dismissed = false
    }
    enum Status {
        case idle
        case working(Activity)
        case done(Date)
    }

    let agent: Agent
    let id: String
    var project = ""
    var pid: Int32?
    var lastEvent: Date
    var status = Status.idle
    /// The last finished tool stays on show briefly, so quick tools are visible.
    var linger: (activity: Activity, until: Date)?
    var turnActive = false
    var subagents: Set<String> = []
    /// Pending requests, keyed by subagent id ("" is the main conversation).
    var attention: [String: Attention] = [:]

    func mood(at now: Date) -> Mood {
        if attention.values.contains(where: { !$0.dismissed && $0.visibleFrom <= now }) { return .needsYou }
        switch status {
        case .idle: return .sleeping
        case .working(let activity):
            if let linger, linger.until > now { return Mood(linger.activity) }
            return Mood(activity)
        case .done(let since):
            return now.timeIntervalSince(since) < SessionStore.doneDuration ? .done : .sleeping
        }
    }
}

/// Folds agent events into the single state the cat should show.
public struct SessionStore {
    static let doneDuration: TimeInterval = 6
    static let permissionGrace: TimeInterval = 1.5
    static let toolLinger: TimeInterval = 2
    static let staleAfter: TimeInterval = 30 * 60

    private(set) var sessions: [String: Session] = [:]

    public init() {}

    public mutating func apply(_ event: AgentEvent) {
        let key = "\(event.agent.rawValue):\(event.sessionID)"
        if event.kind == .sessionEnded {
            sessions[key] = nil
            return
        }
        var s = sessions[key] ?? Session(agent: event.agent, id: key, lastEvent: event.time)
        s.lastEvent = event.time
        if let project = event.project { s.project = project }
        if let pid = event.pid { s.pid = pid }

        let source = event.subagentID ?? ""
        switch event.kind {
        case .sessionStarted, .sessionEnded:
            break
        case .promptSubmitted:
            s.turnActive = true
            s.attention[""] = nil
            s.status = .working(.thinking)
            s.linger = nil
        case .toolStarted:
            if let sub = event.subagentID { s.subagents.insert(sub) } else { s.turnActive = true }
            s.attention[source] = nil
            s.status = .working(event.activity ?? .thinking)
            s.linger = nil
        case .toolFinished:
            s.attention[source] = nil
            if case .working(let activity) = s.status, activity != .thinking {
                s.linger = (activity, event.time + Self.toolLinger)
            }
            s.status = .working(.thinking)
        case .permissionRequested:
            s.attention[source] = .init(visibleFrom: event.time + Self.permissionGrace)
        case .attentionNeeded:
            // A reminder may arrive without its subagent id; don't raise a second alert for it.
            if s.attention.isEmpty {
                s.attention[source] = .init(visibleFrom: event.time)
            } else {
                for id in s.attention.keys { s.attention[id]!.visibleFrom = min(s.attention[id]!.visibleFrom, event.time) }
            }
        case .subagentStarted:
            if let sub = event.subagentID { s.subagents.insert(sub) }
            s.status = .working(.thinking)
        case .subagentStopped:
            guard let sub = event.subagentID, s.subagents.remove(sub) != nil else { break }
            s.attention[sub] = nil
            s.status = s.turnActive || !s.subagents.isEmpty ? .working(.thinking) : .done(event.time)
        case .turnFinished:
            s.turnActive = false
            s.attention[""] = nil
            s.linger = nil
            s.status = s.subagents.isEmpty ? .done(event.time) : .working(.thinking)
        case .turnFailed:
            s.reset()
            s.attention[""] = .init(visibleFrom: event.time)
        case .interrupted:
            s.reset()
        case .wentIdle:
            if s.attention.isEmpty, s.subagents.isEmpty { s.reset() }
        }
        sessions[key] = s
    }

    /// The user has seen the alert: show whatever is underneath until something new happens.
    public mutating func dismissAttention() {
        for key in sessions.keys {
            for id in sessions[key]!.attention.keys { sessions[key]!.attention[id]!.dismissed = true }
        }
    }

    /// Drops sessions whose agent has exited without saying so, or gone quiet for too long.
    public mutating func prune(at now: Date, isAlive: (Int32) -> Bool) {
        sessions = sessions.filter { _, s in
            now.timeIntervalSince(s.lastEvent) < Self.staleAfter && (s.pid.map(isAlive) ?? true)
        }
    }

    public func summaries(at now: Date) -> [SessionSummary] {
        sessions.values.sorted { $0.lastEvent > $1.lastEvent }.map {
            SessionSummary(id: $0.id, agent: $0.agent, project: $0.project, mood: $0.mood(at: now))
        }
    }

    public func display(at now: Date) -> Display {
        let all = summaries(at: now) // newest first
        let waiting = all.last { $0.mood == .needsYou } // longest-waiting first
        let shown = waiting ?? all.first { $0.mood.isWorking } ?? all.first { $0.mood == .done }
        return Display(
            mood: shown?.mood ?? .sleeping,
            session: shown,
            activeCount: all.count { $0.mood.isWorking || $0.mood == .needsYou }
        )
    }
}

private extension Session {
    mutating func reset() {
        turnActive = false
        subagents = []
        attention = [:]
        linger = nil
        status = .idle
    }
}

/// Keeps each working pose on screen long enough to read.
public struct MoodHold {
    static let minimum: TimeInterval = 1.5
    public private(set) var mood = Mood.sleeping
    private var since = Date.distantPast

    public init() {}

    public mutating func update(_ target: Mood, at now: Date) -> Mood {
        guard target != mood else { return mood }
        if mood.isWorking, target != .needsYou, now.timeIntervalSince(since) < Self.minimum { return mood }
        mood = target
        since = now
        return mood
    }
}
