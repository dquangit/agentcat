import AppKit
import SwiftUI

/// A transparent panel that floats over every window, Space and full-screen app
/// without ever taking keyboard focus.
final class CatPanel: NSPanel {
    init() {
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        level = .statusBar
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        isMovable = false // dragging is handled by CatHostingView
        animationBehavior = .none
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }

    /// Moves the panel fully onto whichever screen it is mostly on.
    func clamp(_ origin: NSPoint) -> NSPoint {
        let wanted = NSRect(origin: origin, size: frame.size)
        func overlap(_ screen: NSScreen) -> CGFloat {
            let shared = screen.frame.intersection(wanted)
            return shared.isNull ? 0 : shared.width * shared.height
        }
        let best = NSScreen.screens.filter { overlap($0) > 0 }.max { overlap($0) < overlap($1) }
        guard let area = (best ?? NSScreen.main)?.visibleFrame else { return origin }
        return NSPoint(x: min(max(origin.x, area.minX), area.maxX - wanted.width),
                       y: min(max(origin.y, area.minY), area.maxY - wanted.height))
    }
}

/// Hosts the cat and tells clicks from drags.
final class CatHostingView: NSHostingView<CatView> {
    var onClick: () -> Void = {}
    var onDragEnd: () -> Void = {}
    var onHover: (Bool) -> Void = { _ in }
    /// Whether the cat itself is drawn at a point, measured from the top left.
    var isCat: (CGPoint) -> Bool = { _ in true }
    private var follower: Timer?
    private var grab: (mouse: NSPoint, origin: NSPoint)?
    private var dragged = false

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? { super.hitTest(point) == nil ? nil : self }

    override func mouseDown(with event: NSEvent) {
        guard let window else { return }
        grab = (NSEvent.mouseLocation, window.frame.origin)
        dragged = false
    }

    override func mouseDragged(with event: NSEvent) {
        guard let window, let grab else { return }
        let mouse = NSEvent.mouseLocation
        let dx = mouse.x - grab.mouse.x, dy = mouse.y - grab.mouse.y
        if !dragged, hypot(dx, dy) < 4 { return }
        dragged = true
        window.setFrameOrigin(NSPoint(x: grab.origin.x + dx, y: grab.origin.y + dy))
    }

    override func mouseUp(with event: NSEvent) {
        guard grab != nil else { return }
        grab = nil
        dragged ? onDragEnd() : onClick()
    }

    /// NSHostingView only offers SwiftUI context menus, so open ours directly.
    override func rightMouseDown(with event: NSEvent) {
        if let menu { NSMenu.popUpContextMenu(menu, with: event, for: self) }
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.filter { $0.owner === self && $0.userInfo?["cat"] != nil }.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
                                       owner: self, userInfo: ["cat": true]))
    }

    override func mouseEntered(with event: NSEvent) {
        guard follower == nil else { return }
        let timer = Timer(timeInterval: 0.06, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.followPointer() }
        }
        RunLoop.main.add(timer, forMode: .common)
        follower = timer
        followPointer()
    }

    /// macOS gives this window every click inside the drawn area, gaps included. So while the pointer
    /// is over the window, accept clicks only where the cat is and let the rest fall through.
    private func followPointer() {
        guard grab == nil else { return }
        let mouse = NSEvent.mouseLocation
        guard let window, window.isVisible, window.contentView === self, window.frame.contains(mouse) else {
            follower?.invalidate()
            follower = nil
            window?.ignoresMouseEvents = false
            return onHover(false)
        }
        let over = isCat(CGPoint(x: mouse.x - window.frame.minX, y: window.frame.maxY - mouse.y))
        if window.ignoresMouseEvents == over { window.ignoresMouseEvents = !over }
        onHover(over)
    }
}
