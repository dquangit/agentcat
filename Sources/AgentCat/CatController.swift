import AgentCatCore
import AppKit
import Observation
import SwiftUI

/// Turns agent events into what the cat does.
@MainActor @Observable
final class CatController {
    let animator = CatAnimator()
    private(set) var display = Display(mood: .sleeping, session: nil, activeCount: 0)
    private(set) var hovering = false
    func hover(_ over: Bool) { if over != hovering { hovering = over } }
    var look = SleepFlipbook.Key(coat: .orange, scale: 1, pixels: 2) {
        didSet { if look != oldValue { animator.wake() } }
    }
    /// Whether the user wants the cat to dress up for the holidays, lunar festivals aside.
    var celebrates = true { didSet { dressForSeason(at: .now) } }
    /// Whose lunar festivals to show, or nil for neither.
    var lunarTradition: LunarFestival.Tradition? { didSet { dressForSeason(at: .now) } }

    /// In dev mode, a season picked from the menu, shown whatever the date and settings.
    var previewSeason: Season? { didSet { dressForSeason(at: .now) } }

    private func dressForSeason(at now: Date) {
        var season = Season.current(at: now, lunar: lunarTradition)
        if !celebrates, season == Season.current(at: now) { season = nil } // lunar festivals have their own setting
        season = previewSeason ?? season
        if season != look.season { look.season = season }
    }

    /// True while the cat can't be seen, so nothing needs drawing.
    var paused = false
    /// In dev mode, an act picked from the menu plays in place of what the agents are doing.
    private(set) var preview: Act?

    /// Plays `act` until it is cleared with nil. Picking the same act again starts it over.
    func showPreview(_ act: Act?) {
        preview = act
        if let act { animator.play(act, restart: true) }
        refresh()
    }

    @ObservationIgnored private var store = SessionStore()
    @ObservationIgnored private var hold = MoodHold()
    @ObservationIgnored private var scheduler = IdleScheduler()
    @ObservationIgnored private var emotions = EmotionScheduler()
    /// In dev mode, an emotion picked from the menu, shown in place of the random ones.
    private(set) var previewEmotion: Emotion?
    func showPreviewEmotion(_ emotion: Emotion?) {
        previewEmotion = emotion
        refresh()
    }
    /// Something the sleeping cat is doing for a moment: an idle action, or telling you off for a click.
    @ObservationIgnored private var idle: (act: Act, until: Date)?
    /// What the cat does about being clicked over and over, whatever else it was doing: each act and when it ends.
    @ObservationIgnored private var outburst: [(act: Act, until: Date)] = []
    /// How long it stays away once it has run off.
    static let awayFor: TimeInterval = 60
    @ObservationIgnored private var temper = Temper()
    /// How long the cat asks nicely before it gets angry about it.
    static let angryAfter: TimeInterval = 60
    @ObservationIgnored private var waitingSince: Date?
    @ObservationIgnored private var source: DispatchSourceRead?
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var nextPrune = Date.now
    @ObservationIgnored private var sleepBook: SleepFlipbook?
    @ObservationIgnored private var drawing: (key: SleepFlipbook.Key, task: Task<Void, Never>)?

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
        refresh()
    }

    /// Checks often while something is happening, and rarely while the cat sleeps. New events
    /// refresh straight away either way.
    private func scheduleNextRefresh(resting: Bool) {
        let interval = resting ? 2 : 0.25
        guard timer?.timeInterval != interval else { return }
        timer?.invalidate()
        let timer = Timer(timeInterval: interval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
        timer.tolerance = interval * 0.4
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    /// Swaps in the flipbook once the cat is properly asleep, drawing it first if needed.
    private func settleIntoSleep() {
        guard !animator.isFallingAsleep, !paused else { return }
        if let sleepBook, sleepBook.key == look { return animator.doze(with: sleepBook) }
        guard drawing?.key != look else { return }
        drawing?.task.cancel()
        let key = look
        drawing = (key, Task { [weak self] in
            let book = await SleepFlipbook.draw(key)
            guard let self, !Task.isCancelled else { return }
            sleepBook = book
            drawing = nil
            refresh()
        })
    }

    var sessions: [SessionSummary] { store.summaries(at: .now) }

    /// For when the agents stop reporting: nothing would ever update these sessions again.
    func forgetSessions() {
        store = SessionStore()
        refresh()
    }

    /// Whether something is drawn within a few points of `point`, measured from the view's top left.
    func isCat(at point: CGPoint) -> Bool {
        let reach: CGFloat = 4, now = Date.now
        let canvas = Canvas { [animator, look] c, _ in
            c.translateBy(x: reach - point.x, y: reach - point.y)
            c.scaleBy(x: look.scale, y: look.scale)
            CatRig.draw(animator.pose(at: now), coat: look.coat, season: look.season, at: animator.clock(at: now), in: c)
        }
        guard let image = ImageRenderer(content: canvas.frame(width: reach * 2, height: reach * 2)).cgImage else { return true }
        var alpha = [UInt8](repeating: 0, count: image.width * image.height)
        let area = CGRect(x: 0, y: 0, width: image.width, height: image.height)
        CGContext(data: &alpha, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: image.width,
                  space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.alphaOnly.rawValue)?.draw(image, in: area)
        return alpha.contains { $0 > 90 } // the ground shadow is fainter than this
    }

    func click() {
        let now = Date.now
        if preview != nil {
            animator.poke()
        } else if display.mood == .needsYou {
            store.dismissAttention()
        } else if !outburst.isEmpty {
            return // too busy scratching or running to notice
        } else if case let response = temper.click(at: now), response != .none {
            let settled = 0.4 // each act holds its last pose this long
            if response == .scratch {
                outburst = [(.provoked, now + Poses.provokedLength - settled)]
            } else {
                let left = now + Poses.fleeingLength - settled, back = left + Self.awayFor
                outburst = [(.fleeing, left), (.gone, back), (.returning, back + Poses.returningLength - settled)]
            }
        } else if display.mood == .sleeping, idle == nil {
            begin(.disturbed, at: now)
        } else {
            animator.poke()
        }
        refresh()
    }

    private func begin(_ act: Act, at now: Date) {
        idle = (act, now + Poses.routine(for: act).reduce(0) { $0 + $1.length })
    }

    private func refresh() {
        let now = Date.now
        dressForSeason(at: now)
        if now >= nextPrune {
            store.prune(at: now, isAlive: ProcessTree.isAlive)
            nextPrune = now + 5
        }
        var next = store.display(at: now)
        next.mood = hold.update(next.mood, at: now)
        if next != display { display = next }

        if let preview {
            idle = nil
            outburst = []
            animator.play(preview, at: now)
            animator.feel(preview == .mood(.sleeping) ? nil : previewEmotion, at: now)
            return scheduleNextRefresh(resting: false)
        }

        let asleep = next.mood == .sleeping
        // Nothing may hide that an agent needs you, not even a tantrum: the cat comes straight back
        outburst.removeAll { next.mood == .needsYou || now >= $0.until }
        let provoked = !outburst.isEmpty
        if !asleep || provoked || now >= idle?.until ?? .distantFuture { idle = nil }
        if idle == nil, let action = scheduler.tick(at: now, sleeping: asleep && !provoked && !paused && !animator.still) {
            begin(.idle(action), at: now)
        }
        waitingSince = next.mood == .needsYou ? waitingSince ?? now : nil
        let angry = now.timeIntervalSince(waitingSince ?? now) >= Self.angryAfter
        let act = outburst.first?.act ?? idle?.act ?? (angry ? .angry : .mood(next.mood))
        animator.play(act, at: now)
        let emotion = previewEmotion ?? emotions.tick(at: now)
        animator.feel(act.canFeel ? emotion : nil, at: now)
        let resting = asleep && !provoked && idle == nil && !animator.still
        if resting { settleIntoSleep() }
        scheduleNextRefresh(resting: resting && animator.flipbook != nil)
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
