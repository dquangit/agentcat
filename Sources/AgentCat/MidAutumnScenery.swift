import AgentCatCore
import SwiftUI

/// The Mid-Autumn Festival behind the cat: a full moon, mooncakes and a lantern on a stick, which is a star
/// for Tết Trung Thu and a round one for the Chinese festival.
struct MidAutumnView: View {
    let tradition: LunarFestival.Tradition
    let scale: CGFloat
    /// True when the user has asked macOS to reduce motion.
    let still: Bool

    var body: some View {
        ZStack {
            Canvas { c, _ in
                c.scaleBy(x: scale, y: scale)
                Self.scenery(tradition, c)
            }
            Fireflies(scale: scale, still: still).id("\(scale) \(still)")
        }
    }

    static func scenery(_ tradition: LunarFestival.Tradition, _ c: GraphicsContext) {
        moon(c)
        lantern(tradition, c)
        mooncakes(c)
    }

    private static let gold = Color(red: 1, green: 0.80, blue: 0.30), red = Color(red: 0.90, green: 0.24, blue: 0.22)

    private static func moon(_ c: GraphicsContext) {
        CatRig.shape(CatRig.ellipse(170, 62, 82, 82), Color(red: 1, green: 0.95, blue: 0.72), c, line: 2,
                     ink: Color(red: 0.90, green: 0.76, blue: 0.42))
        for (x, y, size) in [(CGFloat(186), CGFloat(46), CGFloat(15)), (192, 72, 9), (162, 84, 11), (152, 50, 8)] {
            c.fill(CatRig.ellipse(x, y, size, size * 0.85), with: .color(Color(red: 0.96, green: 0.86, blue: 0.56)))
        }
    }

    private static func lantern(_ tradition: LunarFestival.Tradition, _ c: GraphicsContext) {
        var stick = Path()
        stick.move(to: CGPoint(x: 32, y: 180))
        stick.addLine(to: CGPoint(x: 26, y: tradition == .vietnamese ? 70 : 34))
        if tradition == .chinese { stick.addQuadCurve(to: CGPoint(x: 14, y: 40), control: CGPoint(x: 24, y: 28)) }
        c.stroke(stick, with: .color(Palette.line), style: StrokeStyle(lineWidth: 6, lineCap: .round))
        c.stroke(stick, with: .color(Color(red: 0.72, green: 0.52, blue: 0.32)), style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
        guard tradition == .vietnamese else {
            return LunarNewYearView.lantern(1.15, at: CGPoint(x: 15, y: 40), c)
        }
        let centre = CGPoint(x: 26, y: 62)
        CatRig.shape(CatRig.ellipse(centre.x, centre.y, 46, 46), gold.opacity(0.35), c, line: 5)
        c.stroke(CatRig.ellipse(centre.x, centre.y, 46, 46), with: .color(gold), lineWidth: 2)
        let points = (0..<10).map { i in
            let angle = Double(i) * .pi / 5 - .pi / 2, r = i.isMultiple(of: 2) ? 21.5 : 9.0
            return CGPoint(x: centre.x + cos(angle) * r, y: centre.y + sin(angle) * r)
        }
        var star = Path()
        star.addLines(points)
        star.closeSubpath()
        CatRig.shape(star, red, c, line: 2.2)
        for point in points { // its folds
            var fold = Path()
            fold.move(to: centre)
            fold.addLine(to: point)
            c.stroke(fold, with: .color(gold), lineWidth: 1)
        }
    }

    /// On a plate, on the right.
    private static func mooncakes(_ c: GraphicsContext) {
        CatRig.shape(CatRig.ellipse(190, 180, 50, 8), Color(red: 0.93, green: 0.95, blue: 0.98), c, line: 2)
        let crust = Color(red: 0.86, green: 0.58, blue: 0.27), top = Color(red: 0.95, green: 0.72, blue: 0.38)
        for (x, y) in [(CGFloat(179), CGFloat(170)), (201, 170), (190, 157)] {
            CatRig.shape(Path(roundedRect: CGRect(x: x - 11, y: y - 2, width: 22, height: 10), cornerRadius: 3), crust, c, line: 2)
            CatRig.shape(CatRig.ellipse(x, y - 2, 22, 10), top, c, line: 2)
            c.stroke(CatRig.ellipse(x, y - 2, 11, 4.6), with: .color(crust), lineWidth: 1.4)
        }
    }
}

/// Little lights that glow and fade.
private struct Fireflies: NSViewRepresentable {
    let scale: CGFloat
    let still: Bool

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        view.wantsLayer = true
        for (i, spot) in [(58, 22), (92, 12), (120, 30), (8, 108), (44, 118), (206, 118), (168, 122), (14, 16)].enumerated() {
            let light = CALayer()
            light.bounds.size = CGSize(width: 4.5 * scale, height: 4.5 * scale)
            light.cornerRadius = 2.25 * scale
            light.backgroundColor = NSColor(red: 1, green: 0.78, blue: 0.24, alpha: 1).cgColor
            light.position = CGPoint(x: CGFloat(spot.0) * scale, y: (CatPose.canvas.height - CGFloat(spot.1)) * scale)
            if !still {
                let glow = CABasicAnimation(keyPath: "opacity")
                glow.fromValue = 0.1
                glow.toValue = 1
                glow.duration = 1.4 + 0.23 * Double(i % 4)
                glow.timeOffset = 0.6 * Double(i)
                glow.autoreverses = true
                glow.repeatCount = .infinity
                glow.isRemovedOnCompletion = false
                glow.preferredFrameRateRange = CAFrameRateRange(minimum: 8, maximum: 15, preferred: 12)
                light.add(glow, forKey: "glow")
            }
            view.layer?.addSublayer(light)
        }
        return view
    }

    func updateNSView(_ view: NSView, context: Context) {}
}
