import AppKit
import SwiftUI

/// New Year fireworks and a sign with the year. Like the snow, Core Animation plays the fireworks.
struct FireworksView: View {
    let year: Int
    let scale: CGFloat
    /// Leaves the fireworks hanging in the sky.
    let still: Bool

    var body: some View {
        ZStack {
            Bursts(scale: scale, still: still).id("\(scale) \(still)")
            Canvas { c, _ in
                c.scaleBy(x: scale, y: scale)
                Self.sign(year, c)
            }
        }
    }

    /// Stands on the right, with the year above the cat's tail.
    static func sign(_ year: Int, _ outer: GraphicsContext) {
        let c = SeasonView.signpost(at: 189, board: CGRect(x: -25, y: -104, width: 50, height: 25), Color(red: 1, green: 0.84, blue: 0.36), outer)
        // As a String, or it would come out as "2,027"
        c.draw(Text(String(year)).font(.system(size: 17, weight: .heavy, design: .rounded)).foregroundStyle(Palette.line),
               at: CGPoint(x: 0, y: -91.5))
    }
}

private struct Bursts: NSViewRepresentable {
    let scale: CGFloat
    let still: Bool

    /// How often each firework goes off, and how long it lasts.
    private static let period = 10.0, length = 1.8
    private static let bursts: [(at: CGPoint, reach: CGFloat, color: NSColor, start: Double)] = [
        (CGPoint(x: 32, y: 44), 28, NSColor(red: 0.93, green: 0.34, blue: 0.42, alpha: 1), 0.5),
        (CGPoint(x: 178, y: 36), 30, NSColor(red: 0.36, green: 0.55, blue: 0.95, alpha: 1), 3.6),
        (CGPoint(x: 112, y: 32), 26, NSColor(red: 0.96, green: 0.68, blue: 0.16, alpha: 1), 6.9),
    ]

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        view.wantsLayer = true
        for burst in Self.bursts {
            for i in 0..<16 {
                let outer = i.isMultiple(of: 2), angle = Double(i) * .pi / 8
                let reach = burst.reach * (outer ? 1 : 0.55), size: CGFloat = outer ? 4.5 : 3.5
                /// Where the spark is, from 0 as it bursts to 1 as it dies: fast at first, then sinking.
                func place(_ t: Double) -> CGPoint {
                    let out = reach * (1 - pow(1 - t, 3)), y = burst.at.y + sin(angle) * out + 7 * t * t
                    return CGPoint(x: (burst.at.x + cos(angle) * out) * scale, y: (CatPose.canvas.height - y) * scale)
                }

                let spark = CALayer()
                spark.bounds.size = CGSize(width: size * scale, height: size * scale)
                spark.cornerRadius = size * scale / 2
                spark.backgroundColor = burst.color.cgColor
                spark.position = place(0.5)
                if !still {
                    spark.opacity = 0
                    let steps = (0...12).map { Double($0) / 12 }
                    let from = burst.start / Self.period, lasting = Self.length / Self.period
                    let fly = CAKeyframeAnimation(keyPath: "position")
                    fly.values = [place(0)] + steps.map(place) + [place(1)]
                    fly.keyTimes = ([0] + steps.map { from + $0 * lasting } + [1]) as [NSNumber]
                    let glow = CAKeyframeAnimation(keyPath: "opacity")
                    glow.values = [0, 0, 1, 1, 0, 0]
                    glow.keyTimes = [0, from, from + 0.05 * lasting, from + 0.5 * lasting, from + lasting, 1] as [NSNumber]
                    for animation in [fly, glow] {
                        animation.duration = Self.period
                        animation.repeatCount = .infinity
                        animation.isRemovedOnCompletion = false
                        animation.preferredFrameRateRange = CAFrameRateRange(minimum: 10, maximum: 24, preferred: 20)
                        spark.add(animation, forKey: animation.keyPath)
                    }
                }
                view.layer?.addSublayer(spark)
            }
        }
        return view
    }

    func updateNSView(_ view: NSView, context: Context) {}
}
