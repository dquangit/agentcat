import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var panel: CatPanel?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let panel = CatPanel(size: NSSize(width: 180, height: 180))
        panel.contentView = NSHostingView(rootView: Circle().fill(.orange).padding(30))
        let screen = NSScreen.main!.visibleFrame
        panel.setFrameOrigin(NSPoint(x: screen.maxX - 200, y: screen.minY + 20))
        panel.orderFrontRegardless()
        self.panel = panel
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
