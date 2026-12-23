import AppKit
import SwiftUI

/// Christmas snow and a little tree behind the cat. Kept out of `CatRig`, so that flakes don't count as the cat when
/// clicked, and played by Core Animation, so that it keeps falling over the sleep flipbook.
struct SnowView: View {
    let scale: CGFloat
    /// Hangs in the air when the user has asked macOS to reduce motion.
    let still: Bool

    var body: some View {
        ZStack {
            Canvas { c, _ in
                c.scaleBy(x: scale, y: scale)
                Self.scenery(c)
            }
            Falling(scale: scale, still: still, count: 18, colors: [.white], edge: Self.edge).id("\(scale) \(still)")
        }
    }

    /// Outlines the snow, which would vanish on a white window without it.
    static let edge = NSColor(red: 0.66, green: 0.79, blue: 0.92, alpha: 1)

    /// Everything that stands still: the snow on the ground and the tree in it.
    static func scenery(_ c: GraphicsContext) {
        CatRig.shape(drift, Color(red: 0.97, green: 0.99, blue: 1), c, line: 1.5, ink: Color(nsColor: edge))
        tree(c)
    }

    /// Stands on the right, clear of the climbing tree and the scratching post.
    private static func tree(_ outer: GraphicsContext) {
        var c = outer
        c.translateBy(x: 184, y: 180) // the foot of the trunk
        CatRig.shape(Path(CGRect(x: -5, y: -14, width: 10, height: 14)), Color(red: 0.60, green: 0.40, blue: 0.26), c, line: 2.4)
        let green = Color(red: 0.24, green: 0.58, blue: 0.38)
        for (half, bottom, top) in [(CGFloat(28), CGFloat(-11), CGFloat(-50)), (22, -34, -70), (15, -56, -88)] {
            var tier = Path()
            tier.move(to: CGPoint(x: 0, y: top))
            tier.addQuadCurve(to: CGPoint(x: half, y: bottom), control: CGPoint(x: half * 0.4, y: bottom - 12))
            tier.addQuadCurve(to: CGPoint(x: -half, y: bottom), control: CGPoint(x: 0, y: bottom + 7))
            tier.addQuadCurve(to: CGPoint(x: 0, y: top), control: CGPoint(x: -half * 0.4, y: bottom - 12))
            tier.closeSubpath()
            CatRig.shape(tier, green, c, line: 2.4)
        }
        let gold = Color(red: 1, green: 0.80, blue: 0.28), red = Color(red: 0.90, green: 0.26, blue: 0.26)
        let blue = Color(red: 0.48, green: 0.74, blue: 0.96)
        for (x, y, color) in [(CGFloat(-3), CGFloat(-63), red), (8, -42, gold), (-9, -39, blue), (15, -16, red), (0, -19, blue), (-15, -15, gold)] {
            CatRig.shape(CatRig.ellipse(x, y, 7, 7), color, c, line: 1.4)
        }
        var star = Path()
        for i in 0..<10 {
            let angle = Double(i) * .pi / 5 - .pi / 2, r = i.isMultiple(of: 2) ? 8.0 : 3.8
            let point = CGPoint(x: cos(angle) * r, y: sin(angle) * r - 89)
            if i == 0 { star.move(to: point) } else { star.addLine(to: point) }
        }
        star.closeSubpath()
        CatRig.shape(star, gold, c, line: 1.8)
    }

    /// Snow lying on the ground.
    private static let drift: Path = {
        var p = Path()
        p.move(to: CGPoint(x: 8, y: 188))
        p.addCurve(to: CGPoint(x: 72, y: 171), control1: CGPoint(x: 18, y: 176), control2: CGPoint(x: 44, y: 170))
        p.addCurve(to: CGPoint(x: 148, y: 171), control1: CGPoint(x: 98, y: 172), control2: CGPoint(x: 120, y: 167))
        p.addCurve(to: CGPoint(x: 212, y: 188), control1: CGPoint(x: 178, y: 174), control2: CGPoint(x: 202, y: 177))
        p.addQuadCurve(to: CGPoint(x: 8, y: 188), control: CGPoint(x: 110, y: 197))
        p.closeSubpath()
        return p
    }()
}

/// Snowflakes, or anything else that drifts down.
struct Falling: NSViewRepresentable {
    let scale: CGFloat
    let still: Bool
    let count: Int
    let colors: [NSColor]
    let edge: NSColor
    /// Height over width: 1 is round.
    var flatness: CGFloat = 1

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        view.wantsLayer = true
        let top: CGFloat = 6, ground: CGFloat = 180
        for i in 0..<count {
            // Evenly scattered, and the same each time the view is made
            func scatter(_ step: Double) -> Double { (Double(i) * step + 0.3).truncatingRemainder(dividingBy: 1) }
            let x = 10 + 200 * scatter(0.618), size = 4 + 3.5 * scatter(0.414), phase = scatter(0.732)
            let sway = 4 + 5 * scatter(0.236), period = 9 + 5 * scatter(0.303)
            /// Where the flake is, from 0 at the top to 1 on the ground.
            func place(_ t: Double) -> CGPoint {
                let y = top + (ground - top) * t
                return CGPoint(x: (x + sin(t * 4 * .pi) * sway) * scale, y: (CatPose.canvas.height - y) * scale)
            }

            let flake = CALayer()
            flake.bounds.size = CGSize(width: size * scale, height: size * scale * flatness)
            flake.cornerRadius = size * scale * flatness / 2
            flake.setAffineTransform(CGAffineTransform(rotationAngle: CGFloat(i)))
            flake.backgroundColor = colors[i % colors.count].cgColor
            flake.borderColor = edge.cgColor
            flake.borderWidth = scale
            flake.position = place(phase)
            if !still {
                let fall = CAKeyframeAnimation(keyPath: "position")
                fall.values = (0...24).map { NSValue(point: place(Double($0) / 24)) }
                let fade = CAKeyframeAnimation(keyPath: "opacity")
                fade.values = [0, 1, 1, 0]
                fade.keyTimes = [0, 0.08, 0.92, 1]
                for animation in [fall, fade] {
                    animation.duration = period
                    animation.timeOffset = phase * period
                    animation.repeatCount = .infinity
                    animation.isRemovedOnCompletion = false
                    // Slow enough to look smooth at a low rate, which saves power
                    animation.preferredFrameRateRange = CAFrameRateRange(minimum: 8, maximum: 15, preferred: 12)
                    flake.add(animation, forKey: animation.keyPath)
                }
            }
            view.layer?.addSublayer(flake)
        }
        return view
    }

    func updateNSView(_ view: NSView, context: Context) {}
}
