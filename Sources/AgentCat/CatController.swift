import AgentCatCore
import AppKit
import Observation

/// Turns agent events into what the cat does.
@MainActor @Observable
final class CatController {
    let animator = CatAnimator()
    private(set) var display = Display(mood: .sleeping, session: nil, activeCount: 0)
    var hovering = false
    var coat = Coat.orange
    /// True while the cat can't be seen, so nothing needs drawing.
    var paused = false

    @ObservationIgnored private var store = SessionStore()
    @ObservationIgnored private var hold = MoodHold()
    @ObservationIgnored private var scheduler = IdleScheduler()
    @ObservationIgnored private var idle: (action: IdleAction, until: Date)?
    @ObservationIgnored private var source: DispatchSourceRead?
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var nextPrune = Date.now

    func start() {
        if let fd = EventChannel.listen() {
            let source = DispatchSource.makeReadSource(fileDescriptor: fd, queue: .main)
            source.setEventHandler { [weak self] in
                MainActor.assumeIsolated {
                    for event in EventChannel.drain(fd) { self?.store.apply(event) }
                    self?.refresh()
                }
            }
            source.resume()
            self.source = source
        } else {
            NSLog("AgentCat: could not listen on %@", EventChannel.defaultPath)
        }
        let timer = Timer(timeInterval: 0.25, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
        timer.tolerance = 0.1
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    var sessions: [SessionSummary] { store.summaries(at: .now) }

    func click() {
        if display.mood == .needsYou {
            store.dismissAttention()
        } else if display.mood == .sleeping, !animator.still {
            begin(scheduler.pick(), at: .now)
        } else {
            animator.poke()
        }
        refresh()
    }

    private func begin(_ action: IdleAction, at now: Date) { idle = (action, now + action.duration) }

    private func refresh() {
        let now = Date.now
        if now >= nextPrune {
            store.prune(at: now, isAlive: ProcessTree.isAlive)
            nextPrune = now + 5
        }
        var next = store.display(at: now)
        next.mood = hold.update(next.mood, at: now)
        if next != display { display = next }

        let asleep = next.mood == .sleeping
        if !asleep || now >= idle?.until ?? .distantFuture { idle = nil }
        if idle == nil, let action = scheduler.tick(at: now, sleeping: asleep && !paused && !animator.still) {
            begin(action, at: now)
        }
        animator.play(idle.map { .idle($0.action) } ?? .mood(next.mood), at: now)
    }
}

extension Mood {
    var label: String {
        switch self {
        case .sleeping: "Idle"
        case .thinking: "Thinking"
        case .reading: "Reading"
        case .coding: "Coding"
        case .testing: "Testing"
        case .needsYou: "Needs you"
        case .done: "Done"
        }
    }
}
