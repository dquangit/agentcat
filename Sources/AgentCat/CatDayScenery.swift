import SwiftUI

/// International Cat Day behind the cat: a fish cake, a sign and falling confetti.
struct CatDayView: View {
    let scale: CGFloat
    /// True when the user has asked macOS to reduce motion.
    let still: Bool

    var body: some View {
        ZStack {
            Canvas { c, _ in
                c.scaleBy(x: scale, y: scale)
                Self.scenery(c)
            }
            Falling(scale: scale, still: still, count: 12,
                    colors: [NSColor(red: 0.98, green: 0.55, blue: 0.65, alpha: 1), NSColor(red: 0.40, green: 0.78, blue: 0.80, alpha: 1),
                             NSColor(red: 1, green: 0.80, blue: 0.30, alpha: 1)],
                    edge: .clear, flatness: 0.6)
                .id("\(scale) \(still)")
        }
    }

    static func scenery(_ c: GraphicsContext) {
        let sign = SeasonView.signpost(at: 185, board: CGRect(x: -27, y: -132, width: 54, height: 50),
                                       Color(red: 0.60, green: 0.47, blue: 0.84), c)
        for (text, y) in [("It's my", CGFloat(-120)), ("day!", -105)] {
            sign.draw(Text(text).font(.system(size: 13, weight: .heavy, design: .rounded)).foregroundStyle(.white), at: CGPoint(x: 0, y: y))
        }
        sign.fill(CatRig.ellipse(0, -89, 6.5, 5), with: .color(.white)) // a paw print
        for (x, y) in [(CGFloat(-4.5), CGFloat(-92)), (-1.6, -94.5), (1.6, -94.5), (4.5, -92)] {
            sign.fill(CatRig.ellipse(x, y, 2.5, 3), with: .color(.white))
        }
        cake(c)
    }

    /// Two layers at the foot of the sign, with a fish on top.
    private static func cake(_ outer: GraphicsContext) {
        var c = outer
        c.translateBy(x: 190, y: 181)
        let sponge = Color(red: 0.99, green: 0.87, blue: 0.66), icing = Color(red: 0.99, green: 0.70, blue: 0.77)
        CatRig.shape(CatRig.ellipse(0, -1, 48, 7), Color(red: 0.93, green: 0.95, blue: 0.98), c, line: 2)
        for (width, bottom, height) in [(CGFloat(38), CGFloat(-2), CGFloat(15)), (26, -17, 12)] {
            let layer = Path(roundedRect: CGRect(x: -width / 2, y: bottom - height, width: width, height: height), cornerRadius: 3)
            c.fill(layer, with: .color(sponge))
            var inside = c
            inside.clip(to: layer)
            inside.fill(Path(CGRect(x: -width / 2, y: bottom - height, width: width, height: 4.5)), with: .color(icing))
            for x in stride(from: -width / 2 + 3, through: width / 2, by: 6.4) { // icing running down
                inside.fill(CatRig.ellipse(x, bottom - height + 4.5, 5, 6), with: .color(icing))
            }
            c.stroke(layer, with: .color(Palette.line), lineWidth: 2)
        }
        let blue = Color(red: 0.45, green: 0.70, blue: 0.93)
        var tail = Path()
        tail.move(to: CGPoint(x: 6, y: -35))
        tail.addLine(to: CGPoint(x: 14, y: -40))
        tail.addLine(to: CGPoint(x: 14, y: -30))
        tail.closeSubpath()
        CatRig.shape(tail, blue, c, line: 2)
        CatRig.shape(CatRig.ellipse(-1, -35, 19, 11), blue, c, line: 2)
        c.fill(CatRig.ellipse(-6, -36, 2.4, 2.4), with: .color(Palette.line))
    }
}
