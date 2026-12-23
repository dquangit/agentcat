import AgentCatCore
import SwiftUI

/// Lunar New Year behind the cat: a tree in blossom with lanterns, falling petals, and a sign with a
/// wish and the year. Tết has yellow mai blossom, Chinese New Year pink plum blossom.
struct LunarNewYearView: View {
    let newYear: LunarFestival
    let scale: CGFloat
    /// True when the user has asked macOS to reduce motion.
    let still: Bool

    var body: some View {
        ZStack {
            Canvas { c, _ in
                c.scaleBy(x: scale, y: scale)
                Self.tree(newYear.tradition, c)
                Self.sign(newYear, c)
            }
            Lanterns(scale: scale, still: still).id("\(scale) \(still)")
            Falling(scale: scale, still: still, count: 9, colors: [NSColor(Self.petal(newYear.tradition))],
                    edge: NSColor(Self.petalEdge(newYear.tradition)), flatness: 0.6)
                .id("\(scale) \(still) \(newYear.tradition)")
        }
    }

    static func scenery(_ newYear: LunarFestival, _ c: GraphicsContext) {
        tree(newYear.tradition, c)
        for hook in hooks { lantern(hook.size, at: hook.at, c) }
        sign(newYear, c)
    }

    // MARK: Tree

    private static func petal(_ tradition: LunarFestival.Tradition) -> Color {
        tradition == .vietnamese ? Color(red: 1, green: 0.83, blue: 0.25) : Color(red: 0.98, green: 0.62, blue: 0.72)
    }
    private static func petalEdge(_ tradition: LunarFestival.Tradition) -> Color {
        tradition == .vietnamese ? Color(red: 0.85, green: 0.58, blue: 0.10) : Color(red: 0.82, green: 0.32, blue: 0.46)
    }

    /// Stands on the left, its branches above the sleeping cat.
    private static func tree(_ tradition: LunarFestival.Tradition, _ c: GraphicsContext) {
        var wood = Path()
        wood.move(to: CGPoint(x: 22, y: 180))
        wood.addCurve(to: CGPoint(x: 20, y: 74), control1: CGPoint(x: 32, y: 142), control2: CGPoint(x: 10, y: 112))
        var twigs = Path()
        for (from, to, bend) in [(CGPoint(x: 18, y: 92), CGPoint(x: 6, y: 56), CGPoint(x: 9, y: 78)),
                                 (CGPoint(x: 20, y: 76), CGPoint(x: 30, y: 28), CGPoint(x: 18, y: 48)),
                                 (CGPoint(x: 20, y: 74), CGPoint(x: 60, y: 40), CGPoint(x: 34, y: 46))] {
            twigs.move(to: from)
            twigs.addQuadCurve(to: to, control: bend)
        }
        let bark = Color(red: 0.50, green: 0.34, blue: 0.25)
        for (color, extra) in [(Palette.line, CGFloat(4.5)), (bark, 0)] { // the outline, then the bark over it
            c.stroke(wood, with: .color(color), style: StrokeStyle(lineWidth: 6 + extra, lineCap: .round))
            c.stroke(twigs, with: .color(color), style: StrokeStyle(lineWidth: 2.6 + extra, lineCap: .round))
        }
        for (x, y, size) in [(CGFloat(6), CGFloat(54), CGFloat(8)), (13, 76, 6.5), (30, 26, 8.5), (20, 47, 7), (41, 48, 7), (61, 38, 8.5),
                             (28, 68, 6), (10, 36, 5.5), (47, 28, 5.5)] {
            var flower = c
            flower.translateBy(x: x, y: y)
            flower.rotate(by: .degrees(Double(x * 13)))
            for _ in 0..<5 {
                flower.rotate(by: .degrees(72))
                CatRig.shape(CatRig.ellipse(0, -size * 0.55, size * 0.82, size * 0.95), petal(tradition), flower, line: 1.1,
                             ink: petalEdge(tradition))
            }
            flower.fill(CatRig.ellipse(0, 0, size * 0.5, size * 0.5), with: .color(petalEdge(tradition)))
        }
    }

    // MARK: Lanterns

    /// Where the lanterns hang from the branches.
    static let hooks = [(at: CGPoint(x: 12, y: 60), size: CGFloat(1)), (at: CGPoint(x: 50, y: 42), size: CGFloat(0.8))]

    /// Hangs down from `hook`, about 37 long.
    static func lantern(_ size: CGFloat, at hook: CGPoint, _ outer: GraphicsContext) {
        var c = outer
        c.translateBy(x: hook.x, y: hook.y)
        c.scaleBy(x: size, y: size)
        let gold = Color(red: 1, green: 0.80, blue: 0.30)
        for (top, bottom) in [(CGFloat(0), CGFloat(8)), (25, 36)] {
            var string = Path()
            string.move(to: CGPoint(x: 0, y: top))
            string.addLine(to: CGPoint(x: 0, y: bottom))
            c.stroke(string, with: .color(top == 0 ? Palette.line : gold), style: StrokeStyle(lineWidth: top == 0 ? 1.6 : 3.4, lineCap: .round))
        }
        CatRig.shape(CatRig.ellipse(0, 17, 23, 17), Color(red: 0.88, green: 0.20, blue: 0.20), c, line: 2)
        c.stroke(CatRig.ellipse(0, 17, 10, 17), with: .color(Color(red: 0.62, green: 0.08, blue: 0.12)), lineWidth: 1.2)
        for y in [CGFloat(8), 26] {
            CatRig.shape(Path(roundedRect: CGRect(x: -5, y: y - 1.8, width: 10, height: 3.6), cornerRadius: 1.2), gold, c, line: 1.4)
        }
    }

    // MARK: Sign

    /// Each in two lines. The Chinese one, "good fortune, as you wish", is written the same in simplified
    /// and traditional characters. The Vietnamese one means "may everything go as you wish".
    private static func wish(_ tradition: LunarFestival.Tradition) -> (lines: [String], size: CGFloat) {
        switch tradition {
        case .chinese: (["吉祥", "如意"], 16)
        case .vietnamese: (["Vạn Sự", "Như Ý"], 13)
        }
    }

    /// Stands on the right, above the cat's tail.
    private static func sign(_ newYear: LunarFestival, _ outer: GraphicsContext) {
        let gold = Color(red: 1, green: 0.86, blue: 0.42)
        let c = SeasonView.signpost(at: 185, board: CGRect(x: -27, y: -132, width: 54, height: 53), Color(red: 0.80, green: 0.17, blue: 0.17), outer)
        c.stroke(Path(roundedRect: CGRect(x: -24, y: -129, width: 48, height: 47), cornerRadius: 4), with: .color(gold.opacity(0.7)), lineWidth: 1)
        func write(_ text: String, _ size: CGFloat, _ y: CGFloat) {
            c.draw(Text(text).font(.system(size: size, weight: .heavy, design: .rounded)).foregroundStyle(gold), at: CGPoint(x: 0, y: y))
        }
        let wish = wish(newYear.tradition)
        write(wish.lines[0], wish.size, -120)
        write(wish.lines[1], wish.size, -105)
        write(String(newYear.year), 11, -90.5)
    }
}

/// The lanterns, each drawn once and swung by Core Animation.
private struct Lanterns: NSViewRepresentable {
    let scale: CGFloat
    let still: Bool

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        view.wantsLayer = true
        for (i, hook) in LunarNewYearView.hooks.enumerated() {
            let layer = CALayer.drawn(CGSize(width: 32, height: 42), scale) {
                LunarNewYearView.lantern(hook.size, at: CGPoint(x: 16, y: 1), $0)
            }
            layer.anchorPoint = CGPoint(x: 0.5, y: 1 - 1 / 42) // swings about its hook
            layer.position = CGPoint(x: hook.at.x * scale, y: (CatPose.canvas.height - hook.at.y) * scale)
            if !still {
                let swing = CABasicAnimation(keyPath: "transform.rotation.z")
                swing.fromValue = -0.09
                swing.toValue = 0.09
                swing.duration = 1.7 + 0.4 * Double(i)
                swing.autoreverses = true
                swing.repeatCount = .infinity
                swing.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                swing.isRemovedOnCompletion = false
                swing.preferredFrameRateRange = CAFrameRateRange(minimum: 8, maximum: 15, preferred: 12)
                layer.add(swing, forKey: "swing")
            }
            view.layer?.addSublayer(layer)
        }
        return view
    }

    func updateNSView(_ view: NSView, context: Context) {}
}
