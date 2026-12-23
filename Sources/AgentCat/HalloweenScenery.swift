import SwiftUI

/// Halloween behind the cat: two carved pumpkins, and bats flapping overhead.
struct HalloweenView: View {
    let scale: CGFloat
    /// True when the user has asked macOS to reduce motion.
    let still: Bool

    var body: some View {
        ZStack {
            Bats(scale: scale, still: still).id("\(scale) \(still)")
            Canvas { c, _ in
                c.scaleBy(x: scale, y: scale)
                Self.pumpkins(c)
            }
        }
    }

    static func scenery(_ c: GraphicsContext) {
        for flight in flights { bat(at: flight.centre, flight.size, c) }
        pumpkins(c)
    }

    private static func pumpkins(_ c: GraphicsContext) {
        pumpkin(at: CGPoint(x: 192, y: 182), 1, c)
        pumpkin(at: CGPoint(x: 24, y: 181), 0.72, c)
    }

    /// Stands on `foot`, about 50 wide at full size.
    private static func pumpkin(at foot: CGPoint, _ size: CGFloat, _ outer: GraphicsContext) {
        var c = outer
        c.translateBy(x: foot.x, y: foot.y)
        c.scaleBy(x: size, y: size)
        CatRig.shape(Path(roundedRect: CGRect(x: -3, y: -47, width: 7, height: 13), cornerRadius: 2.5), Color(red: 0.38, green: 0.58, blue: 0.30), c, line: 2.2)
        let orange = Color(red: 0.98, green: 0.58, blue: 0.18), glow = Color(red: 1, green: 0.90, blue: 0.42)
        for (x, width) in [(CGFloat(-13), CGFloat(24)), (13, 24), (0, 26)] {
            CatRig.shape(CatRig.ellipse(x, -19, width, 38), orange, c, line: 2.4, ink: Palette.line)
        }
        c.fill(CatRig.ellipse(0, -19, 38, 33), with: .color(orange)) // one smooth face
        for side in [CGFloat(-1), 1] {
            var eye = Path()
            eye.addLines([CGPoint(x: side * 4, y: -21), CGPoint(x: side * 14, y: -21), CGPoint(x: side * 9, y: -30)])
            eye.closeSubpath()
            CatRig.shape(eye, glow, c, line: 1.8)
        }
        var grin = Path()
        grin.addLines([(-15, -15), (-8, -12), (-5, -14.5), (-1, -11), (4, -14), (8, -12), (15, -15), (10, -6), (4, -3.5), (1, -7), (-3, -3), (-10, -6)]
            .map { CGPoint(x: $0.0, y: $0.1) })
        grin.closeSubpath()
        CatRig.shape(grin, glow, c, line: 1.8)
    }

    // MARK: Bats

    /// Each bat flies a figure of eight about its centre.
    static let flights = [(centre: CGPoint(x: 34, y: 42), size: CGFloat(1), reach: CGSize(width: 16, height: 9), period: 7.0),
                          (centre: CGPoint(x: 176, y: 34), size: CGFloat(1.15), reach: CGSize(width: 24, height: 10), period: 9.0),
                          (centre: CGPoint(x: 192, y: 92), size: CGFloat(0.8), reach: CGSize(width: 12, height: 8), period: 6.0)]

    /// About 30 wide.
    static func bat(at centre: CGPoint, _ size: CGFloat, _ outer: GraphicsContext) {
        var c = outer
        c.translateBy(x: centre.x, y: centre.y)
        c.scaleBy(x: size, y: size)
        let hide = Color(red: 0.45, green: 0.34, blue: 0.60)
        for side in [CGFloat(-1), 1] {
            var wing = Path()
            wing.move(to: CGPoint(x: 0, y: -2))
            wing.addQuadCurve(to: CGPoint(x: side * 15, y: -7), control: CGPoint(x: side * 7, y: -9))
            wing.addQuadCurve(to: CGPoint(x: side * 11, y: 3), control: CGPoint(x: side * 15, y: -1))
            wing.addQuadCurve(to: CGPoint(x: side * 6, y: 3), control: CGPoint(x: side * 8, y: -1))
            wing.addQuadCurve(to: CGPoint(x: 0, y: 4), control: CGPoint(x: side * 3, y: 0))
            wing.closeSubpath()
            CatRig.shape(wing, hide, c, line: 1.6)
            var ear = Path()
            ear.addLines([CGPoint(x: side * 0.5, y: -4), CGPoint(x: side * 3.5, y: -9), CGPoint(x: side * 4, y: -2)])
            CatRig.shape(ear, hide, c, line: 1.4)
        }
        CatRig.shape(CatRig.ellipse(0, 0, 9.5, 10), hide, c, line: 1.6)
        for side in [CGFloat(-1), 1] { c.fill(CatRig.ellipse(side * 2, -1, 1.8, 2.2), with: .color(Color(red: 1, green: 0.90, blue: 0.42))) }
    }
}

/// The bats, each drawn once and flown by Core Animation.
private struct Bats: NSViewRepresentable {
    let scale: CGFloat
    let still: Bool

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        view.wantsLayer = true
        for flight in HalloweenView.flights {
            let box = CGSize(width: 36 * flight.size, height: 26 * flight.size)
            let layer = CALayer.drawn(box, scale) { HalloweenView.bat(at: CGPoint(x: box.width / 2, y: box.height / 2), flight.size, $0) }
            func place(_ t: Double) -> CGPoint {
                let a = t * 2 * .pi
                return CGPoint(x: (flight.centre.x + sin(a) * flight.reach.width) * scale,
                               y: (CatPose.canvas.height - flight.centre.y + sin(a * 2) * flight.reach.height) * scale)
            }
            layer.position = place(0)
            if !still {
                let fly = CAKeyframeAnimation(keyPath: "position")
                fly.values = (0...32).map { NSValue(point: place(Double($0) / 32)) }
                fly.duration = flight.period
                let flap = CABasicAnimation(keyPath: "transform.scale.y")
                flap.fromValue = 1
                flap.toValue = 0.45
                flap.duration = 0.28
                flap.autoreverses = true
                for animation in [fly, flap] {
                    animation.repeatCount = .infinity
                    animation.isRemovedOnCompletion = false
                    animation.preferredFrameRateRange = CAFrameRateRange(minimum: 10, maximum: 20, preferred: 15)
                    layer.add(animation, forKey: animation.keyPath)
                }
            }
            view.layer?.addSublayer(layer)
        }
        return view
    }

    func updateNSView(_ view: NSView, context: Context) {}
}
