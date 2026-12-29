import AgentCatCore
import AppKit
import ServiceManagement

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private enum Size: String, CaseIterable {
        case small = "Small", medium = "Medium", large = "Large"
        var scale: CGFloat { switch self { case .small: 0.6; case .medium: 0.85; case .large: 1.15 } }
    }

    /// Debug builds, and the app started with `--dev`, get a Preview menu for playing any act by hand.
    static let devMode: Bool = {
        #if DEBUG
        true
        #else
        CommandLine.arguments.contains("--dev")
        #endif
    }()

    private let controller = CatController()
    private let panel = CatPanel()
    private let defaults = UserDefaults.standard
    private var statusItem: NSStatusItem?
    private var screensAsleep = false

    private var size: Size {
        get { defaults.string(forKey: "size").flatMap(Size.init) ?? .medium }
        set { defaults.set(newValue.rawValue, forKey: "size") }
    }
    private var hidden: Bool {
        get { defaults.bool(forKey: "hidden") }
        set { defaults.set(newValue, forKey: "hidden") }
    }

    private var celebratesHolidays: Bool {
        get { defaults.object(forKey: "holidays") as? Bool ?? true }
        set { defaults.set(newValue, forKey: "holidays") }
    }

    /// Not shown until the user picks a tradition.
    private var lunarTradition: LunarFestival.Tradition? {
        get { defaults.string(forKey: "lunarFestivals").flatMap(LunarFestival.Tradition.init) }
        set { defaults.set(newValue?.rawValue, forKey: "lunarFestivals") }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = NSImage(systemSymbolName: "pawprint.fill", accessibilityDescription: "AgentCat")
        item.menu = makeMenu()
        statusItem = item

        controller.look.coat = defaults.string(forKey: "coat").flatMap(Coat.init) ?? .orange
        controller.celebrates = celebratesHolidays
        controller.lunarTradition = lunarTradition
        showCat()
        restorePosition()
        updateVisibility()
        observeSystem()
        if CommandLine.arguments.contains("--demo") { Task { await demo() } } else { controller.start() }
    }

    // MARK: Window

    private func showCat() {
        controller.look.scale = size.scale
        let view = CatHostingView(rootView: CatView(controller: controller, scale: size.scale))
        view.sizingOptions = []
        view.menu = makeMenu()
        view.onClick = { [controller] in controller.click() }
        view.isCat = { [controller] in controller.isCat(at: $0) }
        view.onHover = { [controller] in controller.hover($0) }
        view.onDragEnd = { [weak self] in self?.settle(animated: true) }
        panel.contentView = view
        panel.setContentSize(CatView.size(scale: size.scale))
    }

    private func restorePosition() {
        if let saved = defaults.string(forKey: "origin") {
            panel.setFrameOrigin(NSPointFromString(saved))
        } else if let area = NSScreen.main?.visibleFrame {
            panel.setFrameOrigin(NSPoint(x: area.maxX - panel.frame.width - 20, y: area.minY + 4))
        }
        panel.setFrameOrigin(panel.clamp(panel.frame.origin))
        sharpenForScreen()
    }

    @objc private func sharpenForScreen() { controller.look.pixels = panel.screen?.backingScaleFactor ?? 2 }

    /// Nudges the cat back on screen if needed and remembers where it is.
    private func settle(animated: Bool) {
        let origin = panel.clamp(panel.frame.origin)
        if origin != panel.frame.origin { panel.setFrame(NSRect(origin: origin, size: panel.frame.size), display: true, animate: animated) }
        defaults.set(NSStringFromPoint(origin), forKey: "origin")
    }

    private func updateVisibility() {
        if hidden { panel.orderOut(nil) } else { panel.orderFrontRegardless() }
        controller.paused = hidden || screensAsleep
    }

    private func observeSystem() {
        let workspace = NSWorkspace.shared.notificationCenter
        workspace.addObserver(self, selector: #selector(screensSlept), name: NSWorkspace.screensDidSleepNotification, object: nil)
        workspace.addObserver(self, selector: #selector(screensWoke), name: NSWorkspace.screensDidWakeNotification, object: nil)
        workspace.addObserver(self, selector: #selector(motionChanged),
                              name: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(screensChanged),
                                               name: NSApplication.didChangeScreenParametersNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(sharpenForScreen),
                                               name: NSWindow.didChangeBackingPropertiesNotification, object: panel)
        motionChanged()
    }

    @objc private func screensSlept() { screensAsleep = true; updateVisibility() }
    @objc private func screensWoke() { screensAsleep = false; updateVisibility() }
    @objc private func screensChanged() { restorePosition() } // returns to its saved spot when that display is back
    @objc private func motionChanged() { controller.animator.still = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }

    // MARK: Menu

    private func makeMenu() -> NSMenu {
        let menu = NSMenu()
        menu.delegate = self
        menu.autoenablesItems = false
        return menu
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        func add(_ title: String, _ action: Selector?, on: Bool = false, to target: NSMenu? = nil, value: Any? = nil) {
            let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
            item.target = self
            item.isEnabled = action != nil
            item.state = on ? .on : .off
            item.representedObject = value
            (target ?? menu).addItem(item)
        }
        let sessions = controller.sessions
        if sessions.isEmpty { add("No agent sessions", nil) }
        for session in sessions {
            let agent = session.agent == .claude ? "Claude Code" : "Codex"
            add("\(session.project.isEmpty ? agent : "\(session.project) (\(agent))") — \(session.mood.label)", nil)
        }
        let observing = AgentHooks.areInstalled
        add(observing ? "Stop Observing Agents" : "Start Observing Agents",
            Self.hookScript(observing ? "uninstall-hooks" : "install-hooks") == nil ? nil : #selector(toggleObserving))
        menu.addItem(.separator())
        func addSubmenu(_ title: String, _ submenu: NSMenu) {
            let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
            item.submenu = submenu
            menu.addItem(item)
        }
        if Self.devMode {
            let previews = NSMenu()
            previews.addItem(.sectionHeader(title: "Seasons"))
            for (index, (title, season)) in Self.seasons.enumerated() {
                add(title, #selector(pickSeason), on: controller.previewSeason == season, to: previews, value: index)
            }
            add("Live", #selector(pickPreview), on: controller.preview == nil, to: previews)
            for (index, (_, act)) in Act.all.enumerated() {
                if index == 0 { previews.addItem(.sectionHeader(title: "Agent states")) }
                if case .idle = act, index == Act.all.firstIndex(where: { if case .idle = $0.1 { true } else { false } }) {
                    previews.addItem(.sectionHeader(title: "Idle actions"))
                }
                add(act.title, #selector(pickPreview), on: controller.preview == act, to: previews, value: index)
            }
            previews.addItem(.sectionHeader(title: "Emotions"))
            for emotion in Emotion.allCases {
                add(emotion.rawValue.capitalized, #selector(pickEmotion), on: controller.previewEmotion == emotion, to: previews,
                    value: emotion.rawValue)
            }
            addSubmenu("Preview", previews)
            menu.addItem(.separator())
        }
        add(hidden ? "Show Cat" : "Hide Cat", #selector(toggleHidden))
        let coats = NSMenu()
        for option in Coat.allCases { add(option.rawValue, #selector(pickCoat), on: option == controller.look.coat, to: coats, value: option.rawValue) }
        addSubmenu("Cat", coats)
        let sizes = NSMenu()
        for option in Size.allCases { add(option.rawValue, #selector(pickSize), on: option == size, to: sizes, value: option.rawValue) }
        addSubmenu("Size", sizes)
        if Season.current(at: .now) != nil { add("Holiday Themes", #selector(toggleHolidays), on: celebratesHolidays) }
        let lunar = NSMenu()
        lunar.autoenablesItems = false
        add("Not Showing", #selector(pickLunar), on: lunarTradition == nil, to: lunar)
        for option in LunarFestival.Tradition.allCases {
            add(option.title, #selector(pickLunar), on: option == lunarTradition, to: lunar, value: option.rawValue)
        }
        if let lunarTradition { // picking one changes nothing until its day, so say when that is
            lunar.addItem(.separator())
            for kind in LunarFestival.Kind.allCases {
                let days = LunarFestival.next(kind, lunarTradition, at: .now).days()
                add("\(lunarTradition.name(of: kind)): \((days.lowerBound..<days.upperBound).formatted(date: .long, time: .omitted))", nil, to: lunar)
            }
        }
        addSubmenu("Lunar Festivals", lunar)
        add("Launch at Login", #selector(toggleLogin), on: SMAppService.mainApp.status == .enabled)
        menu.addItem(.separator())
        add("Quit AgentCat", #selector(quit))
    }

    @objc private func pickPreview(_ item: NSMenuItem) {
        controller.showPreview((item.representedObject as? Int).map { Act.all[$0].1 })
    }

    /// Picking the emotion that is on takes it off again.
    @objc private func pickEmotion(_ item: NSMenuItem) {
        let emotion = (item.representedObject as? String).flatMap(Emotion.init)
        controller.showPreviewEmotion(emotion == controller.previewEmotion ? nil : emotion)
    }

    /// The seasons to preview, each as it will next come round.
    private static var seasons: [(String, Season)] {
        let year = Calendar(identifier: .gregorian).component(.year, from: .now)
        return [("Christmas", .christmas), ("New Year", .newYear(year + 1)), ("Cat Day", .catDay), ("Halloween", .halloween)]
            + LunarFestival.Kind.allCases.flatMap { kind in
                LunarFestival.Tradition.allCases.map { ($0.name(of: kind), .lunar(.next(kind, $0, at: .now))) }
            }
    }

    /// Picking the season that is on goes back to the real date.
    @objc private func pickSeason(_ item: NSMenuItem) {
        guard let index = item.representedObject as? Int else { return }
        let season = Self.seasons[index].1
        controller.previewSeason = season == controller.previewSeason ? nil : season
    }

    @objc private func toggleHidden() { hidden.toggle(); updateVisibility() }
    @objc private func toggleHolidays() {
        celebratesHolidays.toggle()
        controller.celebrates = celebratesHolidays
    }
    @objc private func pickLunar(_ item: NSMenuItem) {
        lunarTradition = (item.representedObject as? String).flatMap(LunarFestival.Tradition.init)
        controller.lunarTradition = lunarTradition
    }
    @objc private func quit() { NSApp.terminate(nil) }

    @objc private func pickCoat(_ item: NSMenuItem) {
        guard let choice = (item.representedObject as? String).flatMap(Coat.init) else { return }
        controller.look.coat = choice
        defaults.set(choice.rawValue, forKey: "coat")
    }

    @objc private func pickSize(_ item: NSMenuItem) {
        guard let choice = (item.representedObject as? String).flatMap(Size.init) else { return }
        let feet = NSPoint(x: panel.frame.midX, y: panel.frame.minY)
        size = choice
        showCat()
        panel.setFrameOrigin(NSPoint(x: feet.x - panel.frame.width / 2, y: feet.y))
        settle(animated: false)
    }

    /// Only the built app has the scripts, so `swift run` can't change the agents' settings.
    private static func hookScript(_ name: String) -> URL? { Bundle.main.url(forResource: name, withExtension: "sh") }

    @objc private func toggleObserving() {
        let stopping = AgentHooks.areInstalled
        let failure = "Couldn't \(stopping ? "stop" : "start") observing agents"
        guard let script = Self.hookScript(stopping ? "uninstall-hooks" : "install-hooks") else { return }
        let process = Process(), pipe = Pipe()
        process.executableURL = URL(filePath: "/bin/bash")
        process.arguments = [script.path]
        process.standardOutput = pipe
        process.standardError = pipe
        do {
            try process.run()
            let output = String(decoding: try pipe.fileHandleForReading.readToEnd() ?? Data(), as: UTF8.self)
            process.waitUntilExit()
            if stopping, !AgentHooks.areInstalled { controller.forgetSessions() }
            if process.terminationStatus != 0 {
                tell(failure, output)
            } else if !stopping {
                if AgentHooks.areInstalled {
                    tell("The cat is observing your agents",
                         "In Codex, run /hooks once and trust the new hooks. Sessions that are already open may need a restart.")
                } else {
                    tell("No agents to observe", "Install Claude Code or Codex first, then try again.")
                }
            }
        } catch {
            tell(failure, error.localizedDescription)
        }
    }

    private func tell(_ title: String, _ details: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = details
        NSApp.activate()
        alert.runModal()
    }

    @objc private func toggleLogin() {
        do {
            if SMAppService.mainApp.status == .enabled { try SMAppService.mainApp.unregister() }
            else { try SMAppService.mainApp.register() }
        } catch {
            let alert = NSAlert(error: error)
            alert.messageText = "Couldn't change Launch at Login"
            NSApp.activate()
            alert.runModal()
        }
    }

    // MARK: Demo

    private func demo() async {
        while true {
            for (_, act) in Act.all {
                controller.animator.play(act)
                let length = Poses.routine(for: act).reduce(0) { $0 + $1.length }
                try? await Task.sleep(for: .seconds(min(length, 11)))
            }
        }
    }
}

extension LunarFestival.Tradition {
    var title: String { self == .chinese ? "Chinese" : "Vietnamese" }

    func name(of kind: LunarFestival.Kind) -> String {
        switch (kind, self) {
        case (.newYear, .chinese): "Chinese New Year"
        case (.newYear, .vietnamese): "Tết"
        case (.midAutumn, .chinese): "Mid-Autumn Festival"
        case (.midAutumn, .vietnamese): "Tết Trung Thu"
        }
    }
}

extension Act {
    /// Every act: the agent states, angry and what clicks lead to, then the idle actions.
    static let all = Mood.allCases.map { ($0.rawValue, Act.mood($0)) } + [("angry", Act.angry), ("disturbed", Act.disturbed),
                                                                ("provoked", Act.provoked), ("fleeing", Act.fleeing),
                                                                ("returning", Act.returning)]
        + IdleAction.allCases.map { ($0.rawValue, Act.idle($0)) }

    /// Whether a random emotion can show on top. Not asleep, celebrating, or already cross.
    var canFeel: Bool {
        switch self {
        case .mood(.sleeping), .mood(.done), .angry, .disturbed, .provoked, .fleeing, .gone, .returning: false
        default: true
        }
    }

    var title: String {
        switch self {
        case .mood(.sleeping): "Sleeping"
        case .mood(let mood): mood.label
        case .angry: "Angry (kept waiting)"
        case .disturbed: "Woken by a click"
        case .provoked: "Clicked too much"
        case .fleeing: "Run away"
        case .gone: "Away"
        case .returning: "Come back"
        case .idle(.stretch): "Stretch"
        case .idle(.groom): "Groom"
        case .idle(.butterfly): "Chase a butterfly"
        case .idle(.yarn): "Play with yarn"
        case .idle(.lookAround): "Look around"
        case .idle(.box): "Hide in a box"
        case .idle(.eat): "Eat"
        case .idle(.climb): "Climb a tree"
        case .idle(.zoomies): "Run around"
        case .idle(.lieDown): "Lie down"
        case .idle(.scratch): "Scratch the post"
        case .idle(.coffee): "Knock over the coffee"
        }
    }
}
