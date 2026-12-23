import Foundation
import Testing
@testable import AgentCatCore

private let t0 = Date(timeIntervalSince1970: 1_000_000)

private func event(_ kind: EventKind, _ activity: Activity? = nil, session: String = "a",
                   sub: String? = nil, at offset: TimeInterval = 0) -> AgentEvent {
    AgentEvent(agent: .claude, sessionID: session, subagentID: sub, kind: kind, activity: activity,
               project: "proj-\(session)", pid: 42, time: t0 + offset)
}

private func mood(_ store: SessionStore, at offset: TimeInterval) -> Mood { store.display(at: t0 + offset).mood }

@Suite struct SessionStoreTests {
    @Test func emptyStoreSleeps() {
        #expect(SessionStore().display(at: t0) == Display(mood: .sleeping, session: nil, activeCount: 0))
    }

    @Test func turnGoesThinkingCodingDoneSleeping() {
        var s = SessionStore()
        s.apply(event(.promptSubmitted))
        #expect(mood(s, at: 0.1) == .thinking)
        s.apply(event(.toolStarted, .coding, at: 1))
        #expect(mood(s, at: 60) == .coding)
        s.apply(event(.toolFinished, at: 60))
        #expect(mood(s, at: 61) == .coding) // lingers so quick tools stay visible
        #expect(mood(s, at: 63) == .thinking)
        s.apply(event(.turnFinished, at: 64))
        #expect(mood(s, at: 65) == .done)
        #expect(mood(s, at: 71) == .sleeping)
    }

    @Test func permissionWaitsBeforeWaving() {
        var s = SessionStore()
        s.apply(event(.toolStarted, .coding))
        s.apply(event(.permissionRequested))
        #expect(mood(s, at: 1) == .coding)
        #expect(mood(s, at: 2) == .needsYou)
        s.apply(event(.toolFinished, at: 3))
        #expect(mood(s, at: 6) == .thinking)
    }

    @Test func attentionBeatsNewerWorkAndDismissRevealsIt() {
        var s = SessionStore()
        s.apply(event(.attentionNeeded, session: "a"))
        s.apply(event(.toolStarted, .testing, session: "b", at: 5))
        #expect(s.display(at: t0 + 6).mood == .needsYou)
        #expect(s.display(at: t0 + 6).session?.project == "proj-a")
        #expect(s.display(at: t0 + 6).activeCount == 2)
        s.dismissAttention()
        #expect(mood(s, at: 6) == .testing)
        s.apply(event(.attentionNeeded, session: "a", at: 7)) // late reminder for the same prompt
        #expect(mood(s, at: 8) == .testing)
        s.apply(event(.toolFinished, session: "a", at: 9))
        s.apply(event(.attentionNeeded, session: "a", at: 10))
        #expect(mood(s, at: 10) == .needsYou)
    }

    @Test func otherSubagentsDoNotClearAttention() {
        var s = SessionStore()
        s.apply(event(.permissionRequested, sub: "x"))
        s.apply(event(.toolFinished, sub: "y", at: 3))
        s.apply(event(.attentionNeeded, at: 6)) // notification without a subagent id
        #expect(mood(s, at: 7) == .needsYou)
        s.apply(event(.toolFinished, sub: "x", at: 8))
        #expect(mood(s, at: 12) == .thinking)
    }

    @Test func latestWorkingSessionWins() {
        var s = SessionStore()
        s.apply(event(.toolStarted, .testing, session: "a"))
        s.apply(event(.toolStarted, .reading, session: "b", at: 1))
        #expect(mood(s, at: 2) == .reading)
        s.apply(event(.turnFinished, session: "b", at: 3))
        #expect(mood(s, at: 4) == .testing)
    }

    @Test func stopWaitsForSubagents() {
        var s = SessionStore()
        s.apply(event(.promptSubmitted))
        s.apply(event(.subagentStarted, sub: "x", at: 1))
        s.apply(event(.turnFinished, at: 2))
        #expect(mood(s, at: 3) == .thinking)
        s.apply(event(.subagentStopped, sub: "x", at: 4))
        #expect(mood(s, at: 5) == .done)
        s.apply(event(.subagentStopped, sub: "ghost", at: 20)) // unknown subagent must not wake the cat
        #expect(mood(s, at: 21) == .sleeping)
    }

    @Test func interruptEndAndFailure() {
        var s = SessionStore()
        s.apply(event(.toolStarted, .coding))
        s.apply(event(.interrupted, at: 1))
        #expect(mood(s, at: 1) == .sleeping)
        s.apply(event(.turnFailed, at: 2))
        #expect(mood(s, at: 2) == .needsYou)
        s.apply(event(.sessionEnded, at: 3))
        #expect(s.sessions.isEmpty)
    }

    @Test func sessionStartMidTurnKeepsState() { // Claude re-sends SessionStart after compaction
        var s = SessionStore()
        s.apply(event(.promptSubmitted))
        s.apply(event(.sessionStarted, at: 1))
        #expect(mood(s, at: 2) == .thinking)
    }

    @Test func pruneRemovesDeadAndStale() {
        var s = SessionStore()
        s.apply(event(.promptSubmitted))
        s.prune(at: t0 + 60) { _ in true }
        #expect(s.sessions.count == 1)
        s.prune(at: t0 + 60) { _ in false }
        #expect(s.sessions.isEmpty)
        s.apply(event(.promptSubmitted))
        s.prune(at: t0 + 31 * 60) { _ in true }
        #expect(s.sessions.isEmpty)
    }
}

@Suite struct MoodHoldTests {
    @Test func holdsWorkingPosesButNotAlerts() {
        var h = MoodHold()
        #expect(h.update(.thinking, at: t0) == .thinking)
        #expect(h.update(.coding, at: t0 + 0.5) == .thinking)
        #expect(h.update(.coding, at: t0 + 1.6) == .coding)
        #expect(h.update(.needsYou, at: t0 + 1.7) == .needsYou)
        #expect(h.update(.reading, at: t0 + 1.8) == .reading)
    }
}

@Suite struct IdleSchedulerTests {
    @Test func firesWithinWindowAndNeverRepeats() {
        var s = IdleScheduler()
        var now = t0
        var last: IdleAction?
        for _ in 0..<60 {
            #expect(s.tick(at: now, sleeping: true) == nil)
            #expect(s.tick(at: now + 59, sleeping: true) == nil)
            now += 181
            let action = s.tick(at: now, sleeping: true)
            #expect(action != nil && action != last)
            last = action
        }
    }

    /// Every action comes up once per round, in a new order each time, even if the cat is woken in between.
    @Test func everyActionGetsItsTurn() {
        var s = IdleScheduler()
        var now = t0, rounds: [[IdleAction]] = []
        for _ in 0..<40 {
            rounds.append(IdleAction.allCases.compactMap { _ in
                _ = s.tick(at: now, sleeping: false)
                _ = s.tick(at: now, sleeping: true)
                now += 181
                return s.tick(at: now, sleeping: true)
            })
        }
        #expect(rounds.allSatisfy { Set($0) == Set(IdleAction.allCases) && $0.count == IdleAction.allCases.count })
        #expect(Set(rounds).count > 1)
        let all = rounds.flatMap { $0 }
        #expect(zip(all, all.dropFirst()).allSatisfy { $0 != $1 })
    }

    @Test func activityResetsTheTimer() {
        var s = IdleScheduler()
        _ = s.tick(at: t0, sleeping: true)
        #expect(s.tick(at: t0 + 400, sleeping: false) == nil)
        #expect(s.tick(at: t0 + 401, sleeping: true) == nil)
    }
}
