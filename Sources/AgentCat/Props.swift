import SwiftUI

/// Things the cat uses. Each is drawn in the same 220 x 200 space as the cat.
enum Props {
    private static func text(_ string: String, size: CGFloat, _ color: Color, at point: CGPoint, _ c: GraphicsContext) {
        c.draw(Text(string).font(.system(size: size, weight: .heavy, design: .rounded)).foregroundStyle(color), at: point)
    }

    /// Floats `count` labels upward from a point, fading in and out.
    private static func floating(_ labels: [String], from origin: CGPoint, rise: CGFloat, period: Double, size: CGFloat,
                                 color: Color, _ t: Double, _ c: GraphicsContext) {
        for (i, label) in labels.enumerated() {
            let cycle = t / period + Double(i) / Double(labels.count)
            let x = CGFloat(cycle.truncatingRemainder(dividingBy: 1))
            let sway = CGFloat(sin(cycle * 2 * .pi)) * 4
            let point = CGPoint(x: origin.x + x * 20 + sway, y: origin.y - x * rise)
            let layer = CatRig.faded(c, sin(x * .pi))
            let scaled = size * (0.7 + x * 0.5)
            for offset in [(-1.5, 0.0), (1.5, 0), (0, -1.5), (0, 1.5)] { // halo, so it reads on any wallpaper
                text(label, size: scaled, .white, at: point + CGPoint(x: offset.0, y: offset.1), layer)
            }
            text(label, size: scaled, color, at: point, layer)
        }
    }

    static func zzz(_ p: CatPose, _ t: Double, _ c: GraphicsContext) {
        floating(["z", "z", "Z"], from: p.head + CGPoint(x: 48, y: -40), rise: 62, period: 5.4, size: 19,
                 color: Color(red: 0.36, green: 0.45, blue: 0.78), t, c)
    }

    static func laptop(_ p: CatPose, _ t: Double, _ c: GraphicsContext) {
        let lid = Path(roundedRect: CGRect(x: 64, y: 139, width: 72, height: 37), cornerRadius: 6)
        CatRig.shape(lid, Color(red: 0.80, green: 0.84, blue: 0.90), c)
        CatRig.shape(Path(roundedRect: CGRect(x: 56, y: 173, width: 88, height: 7), cornerRadius: 3.5),
                     Color(red: 0.66, green: 0.71, blue: 0.79), c)
        // Paw print logo
        let logo = Color.white.opacity(0.95)
        c.fill(CatRig.ellipse(100, 160.5, 10, 8), with: .color(logo))
        for (x, y) in [(CGFloat(93.5), CGFloat(155.5)), (98, 152), (102.5, 152), (107, 155.5)] {
            c.fill(CatRig.ellipse(x, y, 3.8, 4.6), with: .color(logo))
        }
        floating(["{ }", "</>", ";"], from: CGPoint(x: 152, y: 124), rise: 72, period: 3.6, size: 16,
                 color: Color(red: 0.18, green: 0.55, blue: 0.45), t, c)
    }

    static func flask(_ p: CatPose, _ t: Double, _ c: GraphicsContext) {
        var glass = Path()
        glass.move(to: CGPoint(x: 165, y: 118))
        glass.addLine(to: CGPoint(x: 165, y: 138))
        glass.addLine(to: CGPoint(x: 149, y: 170))
        glass.addQuadCurve(to: CGPoint(x: 155, y: 179), control: CGPoint(x: 146, y: 179))
        glass.addLine(to: CGPoint(x: 193, y: 179))
        glass.addQuadCurve(to: CGPoint(x: 199, y: 170), control: CGPoint(x: 202, y: 179))
        glass.addLine(to: CGPoint(x: 183, y: 138))
        glass.addLine(to: CGPoint(x: 183, y: 118))
        glass.closeSubpath()
        c.fill(glass, with: .color(Color(red: 0.90, green: 0.97, blue: 1).opacity(0.85)))

        var inside = c
        inside.clip(to: glass)
        let hue = 0.36 + 0.08 * sin(t * 0.9)
        let liquid = Color(hue: hue, saturation: 0.62, brightness: 0.83)
        var surface = Path()
        surface.move(to: CGPoint(x: 140, y: 182))
        for step in 0...16 {
            let x = 140 + CGFloat(step) * 4.5
            surface.addLine(to: CGPoint(x: x, y: 151 + CGFloat(sin(Double(step) * 0.7 + t * 4)) * 1.6))
        }
        surface.addLine(to: CGPoint(x: 212, y: 182))
        inside.fill(surface, with: .color(liquid))
        for i in 0..<5 {
            let x = (t * 0.7 + Double(i) * 0.37).truncatingRemainder(dividingBy: 1)
            let size = 3 + CGFloat(i % 3) * 1.6
            inside.fill(CatRig.ellipse(159 + CGFloat(i) * 7.5, 177 - CGFloat(x) * 25, size, size), with: .color(.white.opacity(0.75)))
        }
        c.stroke(glass, with: .color(Palette.line), style: StrokeStyle(lineWidth: CatRig.lineWidth, lineJoin: .round))
        CatRig.shape(Path(roundedRect: CGRect(x: 161, y: 113, width: 26, height: 7), cornerRadius: 3.5), .white, c)
        for i in 0..<4 { // bubbles escaping
            let x = CGFloat((t * 0.45 + Double(i) * 0.25).truncatingRemainder(dividingBy: 1))
            let size = 5 + CGFloat(i % 2) * 4 + x * 4
            let bubble = CatRig.ellipse(174 + CGFloat(sin(Double(i) * 2 + t * 2)) * 8, 108 - x * 62, size, size)
            let layer = CatRig.faded(c, sin(x * .pi))
            layer.fill(bubble, with: .color(liquid.opacity(0.75)))
            layer.stroke(bubble, with: .color(Palette.line), lineWidth: 1.6)
        }
    }

    /// Drawn in head space.
    static func goggles(_ c: GraphicsContext) {
        var strap = Path()
        for (from, to) in [(CGFloat(-46), CGFloat(-36)), (-4, 4), (36, 46)] {
            strap.move(to: CGPoint(x: from, y: 1))
            strap.addLine(to: CGPoint(x: to, y: 1))
        }
        c.stroke(strap, with: .color(Palette.line), lineWidth: 7)
        for side in [CGFloat(-1), 1] {
            let lens = CatRig.ellipse(side * 20, 3, 33, 31)
            c.fill(lens, with: .color(Color(red: 0.62, green: 0.88, blue: 0.98).opacity(0.38)))
            c.stroke(lens, with: .color(Palette.line), lineWidth: 7)
            c.stroke(lens, with: .color(Color(red: 0.42, green: 0.60, blue: 0.82)), lineWidth: 3.4)
            var shine = Path()
            shine.move(to: CGPoint(x: side * 20 - 9, y: -1))
            shine.addLine(to: CGPoint(x: side * 20 - 4, y: -7))
            c.stroke(shine, with: .color(.white.opacity(0.9)), style: StrokeStyle(lineWidth: 2.6, lineCap: .round))
        }
    }

    static func thought(_ p: CatPose, _ t: Double, _ c: GraphicsContext) {
        let bob = CGFloat(sin(t * 1.7)) * 1.5
        CatRig.shape(CatRig.ellipse(149, 62 + bob * 0.4, 7, 7), .white, c, line: 2.2)
        CatRig.shape(CatRig.ellipse(158, 51 + bob * 0.7, 11, 10), .white, c, line: 2.2)
        var cloud = Path()
        for (x, y, w, h) in [(CGFloat(168), CGFloat(29), CGFloat(34), CGFloat(27)), (186, 22, 32, 28), (200, 31, 27, 24), (183, 36, 36, 20)] {
            cloud = cloud.union(CatRig.ellipse(x, y + bob, w, h))
        }
        CatRig.shape(cloud, .white, c, line: 2.4)
        for i in 0..<3 {
            let up = max(0, CGFloat(sin(t * 4 - Double(i) * 0.9)))
            c.fill(CatRig.ellipse(173 + CGFloat(i) * 11, 30 + bob - up * 4, 6, 6), with: .color(Palette.line.opacity(0.45 + up * 0.55)))
        }
    }
}
