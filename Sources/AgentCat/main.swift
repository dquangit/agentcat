import AgentCatCore
import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var panel: CatPanel?
    private let animator = CatAnimator()

    func applicationDidFinishLaunching(_ notification: Notification) {
        let size = CatPose.canvas
        let panel = CatPanel(size: size)
        panel.contentView = NSHostingView(rootView: CatView(animator: animator, scale: 1))
        let screen = NSScreen.main!.visibleFrame
        panel.setFrameOrigin(NSPoint(x: screen.maxX - size.width - 20, y: screen.minY + 10))
        panel.orderFrontRegardless()
        self.panel = panel
        if CommandLine.arguments.contains("--demo") { Task { await demo() } }
    }

    private func demo() async {
        while true {
            for mood in [Mood.sleeping, .thinking, .coding, .testing] {
                animator.play(.mood(mood))
                try? await Task.sleep(for: .seconds(6))
            }
        }
    }
}

if let flag = CommandLine.arguments.firstIndex(of: "--snapshots"), flag + 1 < CommandLine.arguments.count {
    Snapshots.write(to: CommandLine.arguments[flag + 1],
                    acts: [Mood.sleeping, .thinking, .coding, .testing].map { ($0.rawValue, Act.mood($0)) },
                    dark: CommandLine.arguments.contains("--dark"))
    exit(0)
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
