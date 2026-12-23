import SwiftUI

/// Things the cat uses. Each is drawn in the same 220 x 200 space as the cat.
enum Props {
    /// Label outlines, traced once: filling a path is far cheaper than laying out text every frame.
    private static let glyphs: [String: Path] = {
        let base = NSFont.systemFont(ofSize: 100, weight: .heavy)
        let font = base.fontDescriptor.withDesign(.rounded).flatMap { NSFont(descriptor: $0, size: 100) } ?? base
        return Dictionary(uniqueKeysWithValues: ["z", "Z", "{ }", "</>", ";", "!", "?", "Meow!", "Grrr!", "Don't touch me!"].map { label in
            let line = CTLineCreateWithAttributedString(NSAttributedString(string: label, attributes: [.font: font]))
            let outline = CGMutablePath()
            for run in CTLineGetGlyphRuns(line) as! [CTRun] {
                let count = CTRunGetGlyphCount(run)
                var ids = [CGGlyph](repeating: 0, count: count), origins = [CGPoint](repeating: .zero, count: count)
                CTRunGetGlyphs(run, CFRange(), &ids)
                CTRunGetPositions(run, CFRange(), &origins)
                let runFont = (CTRunGetAttributes(run) as NSDictionary)[kCTFontAttributeName] as! CTFont
                for (id, origin) in zip(ids, origins) {
                    guard let glyph = CTFontCreatePathForGlyph(runFont, id, nil) else { continue }
                    outline.addPath(glyph, transform: CGAffineTransform(translationX: origin.x, y: origin.y))
                }
            }
            let box = outline.boundingBox
            let centred = CGAffineTransform(scaleX: 0.01, y: -0.01).translatedBy(x: -box.midX, y: -box.midY)
            return (label, Path(outline).applying(centred))
        })
    }()

    private static func text(_ label: String, size: CGFloat, _ color: Color, halo: CGFloat = 3.5, at point: CGPoint, _ c: GraphicsContext) {
        guard let path = glyphs[label]?.applying(.init(translationX: point.x, y: point.y).scaledBy(x: size, y: size)) else { return }
        if halo > 0 { c.stroke(path, with: .color(.white), style: StrokeStyle(lineWidth: halo, lineJoin: .round)) }
        c.fill(path, with: .color(color))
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
            text(label, size: size * (0.7 + x * 0.5), color, at: point, layer)
        }
    }

    static let zzzPeriod = 6.0, dreamPeriod = 4.0 // whole loops, for SleepFlipbook

    static func zzz(_ t: Double, _ c: GraphicsContext) {
        floating(["z", "z", "Z"], from: CGPoint(x: 114, y: 103), rise: 62, period: zzzPeriod, size: 19,
                 color: Color(red: 0.36, green: 0.45, blue: 0.78), t, c)
    }

    static func laptop(_ t: Double, _ c: GraphicsContext) {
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

    static func flask(_ p: CatPose, _ t: Double, _ outer: GraphicsContext) {
        var c = outer
        c.translateBy(x: 174, y: 179)
        c.rotate(by: .degrees(p.flaskTilt))
        c.translateBy(x: -174, y: -179)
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

    private static func cloud(_ lobes: [(CGFloat, CGFloat, CGFloat, CGFloat)]) -> Path {
        lobes.reduce(Path()) { $0.union(CatRig.ellipse($1.0, $1.1, $1.2, $1.3)) }
    }
    private static let thoughtCloud = cloud([(168, 29, 34, 27), (186, 22, 32, 28), (200, 31, 27, 24), (183, 36, 36, 20)])
    private static let dreamCloud = cloud([(148, 54, 44, 38), (172, 42, 44, 38), (196, 54, 36, 34), (170, 64, 60, 28)])

    static func thought(_ t: Double, _ c: GraphicsContext) {
        let bob = CGFloat(sin(t * 1.7)) * 1.5
        CatRig.shape(CatRig.ellipse(149, 62 + bob * 0.4, 7, 7), .white, c, line: 2.2)
        CatRig.shape(CatRig.ellipse(158, 51 + bob * 0.7, 11, 10), .white, c, line: 2.2)
        CatRig.shape(thoughtCloud.offsetBy(dx: 0, dy: bob), .white, c, line: 2.4)
        for i in 0..<3 {
            let up = max(0, CGFloat(sin(t * 4 - Double(i) * 0.9)))
            c.fill(CatRig.ellipse(173 + CGFloat(i) * 11, 30 + bob - up * 4, 6, 6), with: .color(Palette.line.opacity(0.45 + up * 0.55)))
        }
    }

    static func dream(_ t: Double, _ c: GraphicsContext) {
        let turn = t / dreamPeriod * 2 * .pi
        let bob = CGFloat(sin(turn)) * 1.5
        CatRig.shape(CatRig.ellipse(116, 98, 7, 7), .white, c, line: 2.2)
        CatRig.shape(CatRig.ellipse(126, 86 + bob * 0.5, 11, 10), .white, c, line: 2.2)
        CatRig.shape(dreamCloud.offsetBy(dx: 0, dy: bob), .white, c, line: 2.4)
        // A fish swimming past
        var fish = c
        fish.translateBy(x: 171 + CGFloat(cos(turn)) * 7, y: 53 + bob + CGFloat(sin(turn * 2)) * 2.5)
        let wag = CGFloat(sin(turn * 6)) * 3
        var fin = Path()
        fin.move(to: CGPoint(x: 10, y: 0))
        fin.addLine(to: CGPoint(x: 21, y: -8 + wag))
        fin.addLine(to: CGPoint(x: 21, y: 8 + wag))
        fin.closeSubpath()
        let blue = Color(red: 0.45, green: 0.70, blue: 0.92)
        CatRig.shape(fin, blue, fish, line: 2.2)
        CatRig.shape(CatRig.ellipse(0, 0, 28, 17), blue, fish, line: 2.2)
        fish.fill(CatRig.ellipse(-7, -2, 3.4, 3.4), with: .color(Palette.line))
    }

    static func bulb(_ t: Double, _ c: GraphicsContext) {
        let glow = 0.75 + 0.25 * CGFloat(sin(t * 9))
        for i in 0..<8 {
            let a = Double(i) / 8 * 2 * .pi
            var ray = Path()
            ray.move(to: CGPoint(x: 178 + cos(a) * 21, y: 30 + sin(a) * 21))
            ray.addLine(to: CGPoint(x: 178 + cos(a) * (25 + glow * 4), y: 30 + sin(a) * (25 + glow * 4)))
            c.stroke(ray, with: .color(Color(red: 1, green: 0.74, blue: 0.2)), style: StrokeStyle(lineWidth: 3.4, lineCap: .round))
        }
        CatRig.shape(Path(roundedRect: CGRect(x: 172, y: 40, width: 12, height: 11), cornerRadius: 3), Color(white: 0.78), c, line: 2.4)
        CatRig.shape(CatRig.ellipse(178, 30, 27, 27), Color(red: 1, green: 0.88, blue: 0.38), c, line: 2.6)
        c.fill(CatRig.ellipse(173, 25, 7, 8), with: .color(.white.opacity(0.85)))
    }

    /// "Meow!" shouted in the red attention bubble.
    static func meow(_ t: Double, _ c: GraphicsContext) { shout("Meow!", t, c) }
    static func growl(_ t: Double, _ c: GraphicsContext) { shout("Grrr!", t, c) }

    private static func shout(_ word: String, _ t: Double, _ outer: GraphicsContext) {
        var c = outer
        let beat = CGFloat(abs(sin(t * 4.2)))
        c.translateBy(x: 178, y: 62)
        c.scaleBy(x: 0.96 + beat * 0.08, y: 0.96 + beat * 0.08)
        c.rotate(by: .degrees(sin(t * 8.4) * 4))
        var bubble = Path()
        bubble.move(to: CGPoint(x: -22, y: 2))
        bubble.addLine(to: CGPoint(x: -14, y: -14))
        bubble.addLine(to: CGPoint(x: 0, y: -12))
        bubble.closeSubpath()
        bubble = bubble.union(Path(roundedRect: CGRect(x: -30, y: -44, width: 60, height: 33), cornerRadius: 13))
        CatRig.shape(bubble, Color(red: 0.93, green: 0.30, blue: 0.28), c)
        text(word, size: 15, .white, halo: 0, at: CGPoint(x: 0, y: -27.5), c)
    }

    /// A forepaw reaching out of the screen, bigger the nearer it gets, with its claws out.
    static func claws(at paw: CGPoint, _ reach: CGFloat, side: CGFloat, _ coat: Coat, _ outer: GraphicsContext) {
        var c = outer
        c.translateBy(x: paw.x, y: paw.y)
        c.rotate(by: .degrees(side * 14))
        c.scaleBy(x: 0.4 + reach, y: 0.4 + reach)
        for x in [CGFloat(-11), 0, 11] {
            var claw = Path()
            claw.move(to: CGPoint(x: x - 3.6, y: 8))
            claw.addQuadCurve(to: CGPoint(x: x - side * 3, y: 27), control: CGPoint(x: x - 4, y: 18))
            claw.addQuadCurve(to: CGPoint(x: x + 3.6, y: 8), control: CGPoint(x: x + 4, y: 18))
            claw.closeSubpath()
            CatRig.shape(claw, .white, CatRig.faded(c, reach), line: 1.8, ink: coat.line)
        }
        var pad = CatRig.ellipse(0, -2, 36, 28)
        for x in [CGFloat(-11), 0, 11] { pad = pad.union(CatRig.ellipse(x, 7, 13, 14)) }
        CatRig.shape(pad, coat.light, c, line: 2.8, ink: coat.line)
        for x in [CGFloat(-5.5), 5.5] {
            var toe = Path()
            toe.move(to: CGPoint(x: x, y: 5))
            toe.addLine(to: CGPoint(x: x, y: 10))
            c.stroke(toe, with: .color(coat.line), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
        }
    }

    /// Three claw marks torn across the screen, from the upper left or right (`side`) down to the other side.
    static func slashes(_ torn: CGFloat, side: CGFloat, _ c: GraphicsContext) {
        for i in -1...1 {
            let step = CGFloat(i) * 17
            let from = CGPoint(x: 110 + side * (62 + step * 0.5), y: 66 + step), full = CGPoint(x: 110 - side * (22 - step * 0.5), y: 146 + step)
            let to = Poses.mix(from, full, torn)
            let mid = Poses.mix(from, to, 0.5)
            var mark = Path() // pointed at both ends, thickest in the middle
            mark.move(to: from)
            mark.addQuadCurve(to: to, control: CGPoint(x: mid.x - side * 6, y: mid.y - 10))
            mark.addQuadCurve(to: from, control: CGPoint(x: mid.x + side * 1, y: mid.y + 2))
            c.drawLayer { // fades as one shape
                $0.stroke(mark, with: .color(Palette.line), style: StrokeStyle(lineWidth: 4, lineJoin: .round))
                $0.fill(mark, with: .color(.white))
            }
        }
    }

    /// "Don't touch me!" in a speech bubble above the head.
    static func dontTouch(_ outer: GraphicsContext) {
        var bubble = Path()
        bubble.move(to: CGPoint(x: 122, y: 44))
        bubble.addLine(to: CGPoint(x: 128, y: 28))
        bubble.addLine(to: CGPoint(x: 142, y: 28))
        bubble.closeSubpath()
        bubble = bubble.union(Path(roundedRect: CGRect(x: 88, y: 4, width: 128, height: 28), cornerRadius: 13))
        CatRig.shape(bubble, .white, outer, line: 2.6)
        text("Don't touch me!", size: 13.5, Palette.line, halo: 0, at: CGPoint(x: 152, y: 18), outer)
    }

    static func alert(_ t: Double, _ outer: GraphicsContext) {
        var c = outer
        let beat = CGFloat(abs(sin(t * 4.2)))
        c.translateBy(x: 180, y: 62)
        c.scaleBy(x: 0.92 + beat * 0.14, y: 0.92 + beat * 0.14)
        c.rotate(by: .degrees(sin(t * 8.4) * 4))
        var bubble = Path()
        bubble.move(to: CGPoint(x: -18, y: 2))
        bubble.addLine(to: CGPoint(x: -10, y: -13))
        bubble.addLine(to: CGPoint(x: 4, y: -10))
        bubble.closeSubpath()
        bubble = bubble.union(Path(roundedRect: CGRect(x: -19, y: -52, width: 38, height: 43), cornerRadius: 13))
        CatRig.shape(bubble, Color(red: 0.93, green: 0.30, blue: 0.28), c)
        text("!", size: 34, .white, halo: 0, at: CGPoint(x: 0, y: -30.5), c)
    }

    /// A sisal scratching post on the left, scored by `marks`.
    static func post(_ p: CatPose, _ c: GraphicsContext) {
        let rope = Color(red: 0.86, green: 0.73, blue: 0.52), carpet = Color(red: 0.55, green: 0.62, blue: 0.80)
        CatRig.shape(Path(roundedRect: CGRect(x: 6, y: 168, width: 56, height: 12), cornerRadius: 5), carpet, c, line: 2.6)
        let pole = CGRect(x: 21, y: 48, width: 26, height: 122)
        CatRig.shape(Path(pole), rope, c, line: 2.6)
        var inside = c
        inside.clip(to: Path(pole))
        for y in stride(from: pole.minY + 4, to: pole.maxY, by: 7) {
            var turn = Path()
            turn.move(to: CGPoint(x: pole.minX, y: y + 2))
            turn.addLine(to: CGPoint(x: pole.maxX, y: y - 2))
            inside.stroke(turn, with: .color(Palette.line.opacity(0.25)), lineWidth: 1.6)
        }
        if p.marks > 0 { // frayed claw lines
            for i in 0..<4 {
                let x = pole.minX + 6 + CGFloat(i) * 5
                var mark = Path()
                mark.move(to: CGPoint(x: x, y: 74 + CGFloat(i % 2) * 6))
                mark.addLine(to: CGPoint(x: x + 1, y: 74 + CGFloat(i % 2) * 6 + 40 * p.marks))
                inside.stroke(mark, with: .color(Color(red: 0.98, green: 0.92, blue: 0.80)), style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
            }
        }
        CatRig.shape(Path(roundedRect: CGRect(x: 12, y: 40, width: 44, height: 11), cornerRadius: 4), carpet, c, line: 2.6)
    }

    /// A small side table on the right.
    static func table(_ c: GraphicsContext) {
        let wood = Color(red: 0.72, green: 0.50, blue: 0.32)
        for x in [CGFloat(136), 176] { CatRig.shape(Path(roundedRect: CGRect(x: x, y: 132, width: 8, height: 47), cornerRadius: 2), wood, c, line: 2.4) }
        CatRig.shape(Path(roundedRect: CGRect(x: 128, y: 126, width: 62, height: 8), cornerRadius: 3), wood, c, line: 2.6)
    }

    /// A coffee cup standing at `cupAt` (the middle of its base), tipped by `cupTilt` degrees.
    static func cup(_ p: CatPose, _ t: Double, _ outer: GraphicsContext) {
        var c = outer
        c.translateBy(x: p.cupAt.x, y: p.cupAt.y)
        c.rotate(by: .degrees(p.cupTilt))
        if p.cupTilt < 10 {
            for i in 0..<2 {
                let x = CGFloat((t * 0.6 + Double(i) * 0.5).truncatingRemainder(dividingBy: 1))
                var steam = Path()
                let sx = CGFloat(i) * 8 - 4, sy = -28 - x * 12
                steam.move(to: CGPoint(x: sx, y: sy))
                steam.addQuadCurve(to: CGPoint(x: sx, y: sy - 9), control: CGPoint(x: sx + 5, y: sy - 4))
                CatRig.faded(c, sin(x * .pi) * 0.8).stroke(steam, with: .color(.white), style: StrokeStyle(lineWidth: 3, lineCap: .round))
            }
        }
        let teal = Color(red: 0.40, green: 0.76, blue: 0.77)
        // The handle turns away as the cup rolls over: lying down with it showing, the cup looks like a bag
        let handle = CatRig.faded(c, max(0, 1 - p.cupTilt / 50))
        handle.stroke(CatRig.ellipse(-12, -13, 12, 12), with: .color(Palette.line), lineWidth: 6)
        handle.stroke(CatRig.ellipse(-12, -13, 12, 12), with: .color(teal), lineWidth: 2)
        CatRig.shape(Path(roundedRect: CGRect(x: -10, y: -27, width: 20, height: 27), cornerRadius: 4), teal, c, line: 2.6)
        // The rim: coffee seen from above while it stands, the open end once it lies on its side
        CatRig.shape(CatRig.ellipse(0, -27, 20, 7), Color(red: 0.42, green: 0.25, blue: 0.14), c, line: 2.2)
    }

    /// Spilt coffee on the floor, spreading with `spill`, and drops flying for a moment as it lands.
    static func spill(_ p: CatPose, _ c: GraphicsContext) {
        let coffee = Color(red: 0.45, green: 0.27, blue: 0.14)
        let w = 42 * p.spill
        CatRig.shape(CatRig.ellipse(194, 176, w, 10 * p.spill), coffee, c, line: 2.2)
        c.fill(CatRig.ellipse(198, 175, w * 0.3, 2.6 * p.spill), with: .color(.white.opacity(0.35)))
        guard p.splash > 0, p.splash < 1 else { return }
        for (dx, rise) in [(CGFloat(-16), CGFloat(22)), (-6, 30), (8, 28), (16, 18)] {
            let a = p.splash
            let drop = CGPoint(x: 196 + dx * a, y: 174 - rise * sin(a * .pi))
            CatRig.faded(c, 1 - a * 0.7).fill(CatRig.ellipse(drop.x, drop.y, 4.5, 4.5), with: .color(coffee))
        }
    }

    /// The cartoon anger mark: four strokes bending in towards the middle.
    static func vein(_ t: Double, _ outer: GraphicsContext) {
        var c = outer
        let beat = 0.9 + 0.18 * CGFloat(abs(sin(t * 3.4)))
        c.translateBy(x: 44, y: 58) // left of the head, clear of the "!"
        c.scaleBy(x: beat, y: beat)
        for i in 0..<4 {
            var mark = c
            mark.rotate(by: .degrees(Double(i) * 90 + 45))
            var arc = Path()
            arc.move(to: CGPoint(x: -7, y: -12))
            arc.addQuadCurve(to: CGPoint(x: 7, y: -12), control: CGPoint(x: 0, y: -2))
            mark.stroke(arc, with: .color(.white), style: StrokeStyle(lineWidth: 7, lineCap: .round))
            mark.stroke(arc, with: .color(Color(red: 0.86, green: 0.18, blue: 0.20)), style: StrokeStyle(lineWidth: 3.6, lineCap: .round))
        }
    }

    static func question(_ at: CGPoint, _ t: Double, _ c: GraphicsContext) {
        text("?", size: 34, Color(red: 0.36, green: 0.45, blue: 0.78), halo: 5, at: CGPoint(x: at.x, y: at.y + CGFloat(sin(t * 4)) * 3), c)
    }

    // MARK: Reading

    static func book(_ p: CatPose, _ coat: Coat, _ c: GraphicsContext) {
        func leaf(_ tip: CGFloat, _ rise: CGFloat, _ color: Color, line: CGFloat = CatRig.lineWidth) {
            var path = Path()
            path.move(to: CGPoint(x: 100, y: 147 - rise))
            path.addQuadCurve(to: CGPoint(x: 100 + tip, y: 141 - rise), control: CGPoint(x: 100 + tip * 0.5, y: 137 - rise))
            path.addLine(to: CGPoint(x: 100 + tip, y: 173))
            path.addQuadCurve(to: CGPoint(x: 100, y: 179), control: CGPoint(x: 100 + tip * 0.5, y: 170))
            path.closeSubpath()
            CatRig.shape(path, color, c, line: line)
        }
        for side in [CGFloat(-46), 46] { leaf(side, 5, .white, line: 2) }
        if p.page > 0.01, p.page < 0.99 { // turning from right to left
            let angle = Double(p.page) * .pi
            leaf(44 * CGFloat(cos(angle)), 6 + 18 * CGFloat(sin(angle)), Color(white: 0.97), line: 2)
        }
        let cover = Color(red: 0.55, green: 0.42, blue: 0.78)
        for side in [CGFloat(-50), 50] { leaf(side, 0, cover) }
        c.fill(CatRig.ellipse(73, 157, 15, 9), with: .color(.white.opacity(0.85))) // a fish on the cover
        var fin = Path()
        fin.move(to: CGPoint(x: 79, y: 157)); fin.addLine(to: CGPoint(x: 86, y: 152)); fin.addLine(to: CGPoint(x: 86, y: 162))
        c.fill(fin, with: .color(.white.opacity(0.85)))
        for paw in [p.pawL, p.pawR] { CatRig.shape(CatRig.ellipse(paw.x, paw.y, 15, 14), coat.light, c, line: 2.6) }
    }

    /// Drawn in head space.
    static func glasses(_ c: GraphicsContext) {
        var bridge = Path()
        bridge.move(to: CGPoint(x: -6, y: 2))
        bridge.addQuadCurve(to: CGPoint(x: 6, y: 2), control: CGPoint(x: 0, y: -2))
        c.stroke(bridge, with: .color(Palette.line), lineWidth: 2.6)
        for side in [CGFloat(-1), 1] {
            let lens = CatRig.ellipse(side * 20, 4, 28, 27)
            c.fill(lens, with: .color(.white.opacity(0.22)))
            c.stroke(lens, with: .color(Palette.line), lineWidth: 2.6)
        }
    }

    /// Sits between the ears, with the tip flopped over to one side.
    static func santaHat(_ c: GraphicsContext) {
        var cone = Path()
        cone.move(to: CGPoint(x: -22, y: -33))
        cone.addCurve(to: CGPoint(x: 6, y: -56), control1: CGPoint(x: -19, y: -47), control2: CGPoint(x: -8, y: -56))
        cone.addQuadCurve(to: CGPoint(x: 31, y: -45), control: CGPoint(x: 23, y: -56))
        cone.addLine(to: CGPoint(x: 20, y: -42))
        cone.addQuadCurve(to: CGPoint(x: 22, y: -33), control: CGPoint(x: 22, y: -38))
        cone.closeSubpath()
        CatRig.shape(cone, Color(red: 0.86, green: 0.18, blue: 0.20), c)
        let fluff = Color(red: 1, green: 0.99, blue: 0.97)
        CatRig.shape(CatRig.ellipse(31, -44, 13, 13), fluff, c, line: 2.4)
        CatRig.shape(Path(roundedRect: CGRect(x: -27, y: -39, width: 54, height: 12), cornerRadius: 6), fluff, c, line: 2.6)
    }

    /// A striped paper cone for New Year.
    static func partyHat(_ c: GraphicsContext) {
        var cone = Path()
        cone.move(to: CGPoint(x: -18, y: -31))
        cone.addLine(to: CGPoint(x: 0, y: -55))
        cone.addLine(to: CGPoint(x: 18, y: -31))
        cone.addQuadCurve(to: CGPoint(x: -18, y: -31), control: CGPoint(x: 0, y: -24))
        cone.closeSubpath()
        c.fill(cone, with: .color(Color(red: 0.55, green: 0.40, blue: 0.85)))
        var inside = c
        inside.clip(to: cone)
        for x in [CGFloat(-20), -4, 12] {
            var stripe = Path()
            stripe.move(to: CGPoint(x: x, y: -22))
            stripe.addLine(to: CGPoint(x: x + 20, y: -58))
            inside.stroke(stripe, with: .color(Color(red: 0.40, green: 0.85, blue: 0.82)), lineWidth: 5)
        }
        c.stroke(cone, with: .color(Palette.line), style: StrokeStyle(lineWidth: CatRig.lineWidth, lineJoin: .round))
        CatRig.shape(CatRig.ellipse(0, -53, 11, 11), Color(red: 1, green: 0.82, blue: 0.30), c, line: 2.4)
    }

    /// A gold crown, for International Cat Day.
    static func crown(_ c: GraphicsContext) {
        var crown = Path()
        crown.move(to: CGPoint(x: -22, y: -28))
        crown.addLines([CGPoint(x: -22, y: -28), CGPoint(x: -25, y: -48), CGPoint(x: -12, y: -40), CGPoint(x: 0, y: -53),
                        CGPoint(x: 12, y: -40), CGPoint(x: 25, y: -48), CGPoint(x: 22, y: -28)])
        crown.addQuadCurve(to: CGPoint(x: -22, y: -28), control: CGPoint(x: 0, y: -34))
        crown.closeSubpath()
        CatRig.shape(crown, Color(red: 1, green: 0.82, blue: 0.27), c)
        let ruby = Color(red: 0.90, green: 0.27, blue: 0.35), sapphire = Color(red: 0.36, green: 0.62, blue: 0.93)
        for (x, y, color) in [(CGFloat(-13), CGFloat(-34), sapphire), (0, -37, ruby), (13, -34, sapphire)] {
            CatRig.shape(CatRig.ellipse(x, y, 6.5, 6.5), color, c, line: 1.6)
        }
        for (x, y) in [(CGFloat(-25), CGFloat(-49)), (0, -53), (25, -49)] {
            CatRig.shape(CatRig.ellipse(x, y, 6, 6), Color(red: 1, green: 0.93, blue: 0.62), c, line: 1.8)
        }
    }

    /// A witch's hat with a crooked tip, for Halloween.
    static func witchHat(_ c: GraphicsContext) {
        let cloth = Color(red: 0.42, green: 0.28, blue: 0.62)
        CatRig.shape(CatRig.ellipse(0, -31, 76, 13), cloth, c)
        var cone = Path()
        cone.move(to: CGPoint(x: -20, y: -32))
        cone.addQuadCurve(to: CGPoint(x: -3, y: -56), control: CGPoint(x: -12, y: -48))
        cone.addQuadCurve(to: CGPoint(x: 21, y: -51), control: CGPoint(x: 8, y: -60))
        cone.addQuadCurve(to: CGPoint(x: 12, y: -47), control: CGPoint(x: 14, y: -52))
        cone.addQuadCurve(to: CGPoint(x: 20, y: -32), control: CGPoint(x: 15, y: -40))
        cone.addQuadCurve(to: CGPoint(x: -20, y: -32), control: CGPoint(x: 0, y: -27))
        cone.closeSubpath()
        c.fill(cone, with: .color(cloth))
        var inside = c
        inside.clip(to: cone)
        var band = Path()
        band.move(to: CGPoint(x: -24, y: -35))
        band.addQuadCurve(to: CGPoint(x: 24, y: -35), control: CGPoint(x: 0, y: -30))
        inside.stroke(band, with: .color(Color(red: 0.98, green: 0.58, blue: 0.18)), lineWidth: 6)
        c.stroke(cone, with: .color(Palette.line), style: StrokeStyle(lineWidth: CatRig.lineWidth, lineJoin: .round))
        c.stroke(Path(roundedRect: CGRect(x: -4, y: -36.5, width: 8, height: 7), cornerRadius: 1.5), with: .color(Color(red: 1, green: 0.86, blue: 0.36)), lineWidth: 2)
    }

    /// A headband with the ears of the rabbit in the moon, for the Mid-Autumn Festival.
    static func rabbitEars(_ c: GraphicsContext) {
        let white = Color(red: 1, green: 0.99, blue: 0.97)
        for side in [CGFloat(-1), 1] {
            var ear = c
            ear.translateBy(x: side * 9, y: -34)
            ear.rotate(by: .degrees(Double(side) * 8))
            CatRig.shape(CatRig.ellipse(0, -10, 13, 27), white, ear, line: 2.6)
            ear.fill(CatRig.ellipse(0, -9, 5.5, 17), with: .color(Palette.pink.opacity(0.85)))
        }
        var band = Path()
        band.move(to: CGPoint(x: -27, y: -27))
        band.addQuadCurve(to: CGPoint(x: 27, y: -27), control: CGPoint(x: 0, y: -41))
        c.stroke(band, with: .color(Palette.line), style: StrokeStyle(lineWidth: 8.5, lineCap: .round))
        c.stroke(band, with: .color(Color(red: 0.98, green: 0.66, blue: 0.72)), style: StrokeStyle(lineWidth: 4, lineCap: .round))
    }

    /// A nón lá, the Vietnamese leaf hat, for Tết. The ears stick out behind it.
    static func leafHat(_ c: GraphicsContext) {
        /// The cone from its tip down to `t` of its height, with the near side of the rim curving down.
        func cone(_ t: CGFloat) -> (left: CGPoint, right: CGPoint, dip: CGPoint) {
            let y = -58 + 32 * t
            return (CGPoint(x: -45 * t, y: y), CGPoint(x: 45 * t, y: y), CGPoint(x: 0, y: y + 11 * t))
        }
        let rim = cone(1)
        var hat = Path()
        hat.move(to: CGPoint(x: 0, y: -58))
        hat.addLine(to: rim.right)
        hat.addQuadCurve(to: rim.left, control: rim.dip)
        hat.closeSubpath()
        c.fill(hat, with: .color(Color(red: 0.97, green: 0.89, blue: 0.68)))
        var inside = c
        inside.clip(to: hat)
        let straw = Color(red: 0.80, green: 0.64, blue: 0.38)
        for t in [CGFloat(0.3), 0.54, 0.78] { // the bamboo hoops
            let hoop = cone(t)
            var line = Path()
            line.move(to: hoop.left)
            line.addQuadCurve(to: hoop.right, control: hoop.dip)
            inside.stroke(line, with: .color(straw), lineWidth: 1.6)
        }
        c.stroke(hat, with: .color(Palette.line), style: StrokeStyle(lineWidth: CatRig.lineWidth, lineJoin: .round))
    }

    /// A red silk cap with a gold band, for Chinese New Year.
    static func silkCap(_ c: GraphicsContext) {
        let gold = Color(red: 1, green: 0.80, blue: 0.30)
        var dome = Path()
        dome.move(to: CGPoint(x: -24, y: -31))
        dome.addCurve(to: CGPoint(x: 24, y: -31), control1: CGPoint(x: -22, y: -59), control2: CGPoint(x: 22, y: -59))
        dome.closeSubpath()
        CatRig.shape(dome, Color(red: 0.84, green: 0.16, blue: 0.18), c)
        for side in [CGFloat(-1), 1] { // its panels
            var seam = Path()
            seam.move(to: CGPoint(x: 0, y: -51))
            seam.addQuadCurve(to: CGPoint(x: side * 9, y: -34), control: CGPoint(x: side * 8, y: -45))
            c.stroke(seam, with: .color(Color(red: 0.60, green: 0.07, blue: 0.11)), lineWidth: 1.6)
        }
        CatRig.shape(CatRig.ellipse(0, -53, 8, 8), gold, c, line: 2.2)
        var band = Path()
        band.move(to: CGPoint(x: -25, y: -30))
        band.addQuadCurve(to: CGPoint(x: 25, y: -30), control: CGPoint(x: 0, y: -38))
        c.stroke(band, with: .color(Palette.line), style: StrokeStyle(lineWidth: 10, lineCap: .round))
        c.stroke(band, with: .color(gold), style: StrokeStyle(lineWidth: 5.4, lineCap: .round))
    }

    // MARK: Coffee, smoke and celebration

    static func mug(_ p: CatPose, _ coat: Coat, _ t: Double, _ outer: GraphicsContext) {
        var c = outer
        c.translateBy(x: p.pawR.x - 13, y: p.pawR.y - 4)
        c.rotate(by: .degrees(p.mugTilt))
        for i in 0..<2 {
            let x = CGFloat((t * 0.6 + Double(i) * 0.5).truncatingRemainder(dividingBy: 1))
            var steam = Path()
            let sx = CGFloat(i) * 8 - 4, sy = -14 - x * 14
            steam.move(to: CGPoint(x: sx, y: sy))
            steam.addQuadCurve(to: CGPoint(x: sx, y: sy - 10), control: CGPoint(x: sx + 5, y: sy - 5))
            CatRig.faded(c, sin(x * .pi) * 0.8).stroke(steam, with: .color(.white), style: StrokeStyle(lineWidth: 3, lineCap: .round))
        }
        c.stroke(CatRig.ellipse(12, 0, 12, 12), with: .color(Palette.line), lineWidth: 6)
        c.stroke(CatRig.ellipse(12, 0, 12, 12), with: .color(Color(red: 0.32, green: 0.68, blue: 0.70)), lineWidth: 2)
        CatRig.shape(Path(roundedRect: CGRect(x: -11, y: -12, width: 22, height: 24), cornerRadius: 5), Color(red: 0.40, green: 0.76, blue: 0.77), c, line: 2.6)
        c.fill(CatRig.ellipse(13, 2, 13, 13), with: .color(coat.light))
        c.stroke(CatRig.ellipse(13, 2, 13, 13), with: .color(Palette.line), lineWidth: 2.2)
    }

    static func puff(_ age: CGFloat, _ c: GraphicsContext) {
        CatRig.faded(c, max(0, 1 - age * age)).drawLayer { layer in // fade as one shape
        for i in 0..<7 {
            let a = CGFloat(i) / 7 * 2 * .pi, reach = 8 + age * 25
            let size = 17 + age * 15 + CGFloat(i % 3) * 4
            CatRig.shape(CatRig.ellipse(174 + cos(a) * reach, 98 - age * 24 + sin(a) * reach * 0.75, size, size), Color(white: 0.93), layer, line: 2.2)
        }
        layer.fill(CatRig.ellipse(174, 98 - age * 24, 34 + age * 34, 30 + age * 26), with: .color(Color(white: 0.96)))
        }
    }

    static func confetti(_ age: CGFloat, _ c: GraphicsContext) {
        let colors = [Color(red: 0.95, green: 0.36, blue: 0.40), Color(red: 0.99, green: 0.78, blue: 0.25),
                      Color(red: 0.35, green: 0.75, blue: 0.55), Color(red: 0.38, green: 0.58, blue: 0.93)]
        let layer = CatRig.faded(c, min(1, (1 - age) * 3))
        for i in 0..<26 {
            let n = CGFloat(i)
            let angle = -CGFloat.pi * (0.12 + 0.76 * (n * 0.618).truncatingRemainder(dividingBy: 1))
            let speed = 95 + 60 * (n * 0.377).truncatingRemainder(dividingBy: 1)
            let x = 100 + cos(angle) * speed * age * 1.15
            let y = 78 + sin(angle) * speed * age * 1.25 + 175 * age * age
            var piece = layer
            piece.translateBy(x: x, y: y)
            piece.rotate(by: .degrees(Double(n * 47 + age * 620)))
            piece.fill(Path(CGRect(x: -3.5, y: -2, width: 7, height: 4.5 * abs(cos(age * 12 + n)) + 1)), with: .color(colors[i % 4]))
        }
    }

    // MARK: Toys

    static func yarn(_ p: CatPose, _ outer: GraphicsContext) {
        let pink = Color(red: 0.93, green: 0.45, blue: 0.62)
        var thread = Path()
        thread.move(to: CGPoint(x: 206, y: 179))
        thread.addCurve(to: CGPoint(x: p.yarnAt.x, y: p.yarnAt.y + 11), control1: CGPoint(x: 186, y: 168), control2: CGPoint(x: 178, y: 186))
        outer.stroke(thread, with: .color(Palette.line), style: StrokeStyle(lineWidth: 4.6, lineCap: .round))
        outer.stroke(thread, with: .color(pink), style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
        var c = outer
        c.translateBy(x: p.yarnAt.x, y: p.yarnAt.y)
        c.rotate(by: .degrees(Double(p.yarnAt.x) * 4.2))
        let ball = CatRig.ellipse(0, 0, 29, 29)
        c.fill(ball, with: .color(pink))
        var inside = c
        inside.clip(to: ball)
        for i in -1...1 {
            var strand = Path()
            strand.move(to: CGPoint(x: -15, y: CGFloat(i) * 8))
            strand.addQuadCurve(to: CGPoint(x: 15, y: CGFloat(i) * 8), control: CGPoint(x: 0, y: CGFloat(i) * 8 - 9))
            inside.stroke(strand, with: .color(Color(red: 0.75, green: 0.28, blue: 0.46)), lineWidth: 2.2)
        }
        c.stroke(ball, with: .color(Palette.line), lineWidth: CatRig.lineWidth)
    }

    static func butterfly(_ p: CatPose, _ t: Double, _ outer: GraphicsContext) {
        var c = outer
        c.translateBy(x: p.butterflyAt.x, y: p.butterflyAt.y)
        let flap = 0.35 + 0.65 * CGFloat(abs(sin(t * 11)))
        for side in [CGFloat(-1), 1] {
            CatRig.shape(CatRig.ellipse(side * 7.5 * flap, -4, 14 * flap, 15), Color(red: 0.47, green: 0.62, blue: 0.95), c, line: 2)
            CatRig.shape(CatRig.ellipse(side * 6 * flap, 6, 10 * flap, 10), Color(red: 0.70, green: 0.55, blue: 0.93), c, line: 2)
        }
        c.fill(Path(roundedRect: CGRect(x: -1.8, y: -8, width: 3.6, height: 18), cornerRadius: 1.8), with: .color(Palette.line))
    }

    private static let cardboard = Color(red: 0.82, green: 0.64, blue: 0.43)

    static func boxBack(_ c: GraphicsContext) {
        CatRig.shape(Path(CGRect(x: 46, y: 122, width: 108, height: 40)), Color(red: 0.55, green: 0.39, blue: 0.25), c)
    }

    static func boxFront(_ p: CatPose, _ coat: Coat, _ c: GraphicsContext) {
        CatRig.shape(Path(roundedRect: CGRect(x: 42, y: 130, width: 116, height: 49), cornerRadius: 2), cardboard, c)
        c.fill(Path(CGRect(x: 91, y: 131.5, width: 18, height: 19)), with: .color(Color(red: 0.91, green: 0.78, blue: 0.58)))
        for side in [CGFloat(-1), 1] { // open flaps
            var flap = Path()
            flap.move(to: CGPoint(x: 100 + side * 58, y: 130))
            flap.addLine(to: CGPoint(x: 100 + side * 80, y: 142))
            flap.addLine(to: CGPoint(x: 100 + side * 76, y: 154))
            flap.addLine(to: CGPoint(x: 100 + side * 58, y: 144))
            flap.closeSubpath()
            CatRig.shape(flap, Color(red: 0.88, green: 0.71, blue: 0.50), c)
        }
        // Paws hooked over the rim whenever the cat is looking out
        let grip = CatRig.faded(c, min(1, max(0, (p.lift + 60) / 18)))
        for x in [CGFloat(70), 130] { CatRig.shape(CatRig.ellipse(x, 131, 18, 15), coat.light, grip, line: 2.6) }
    }

    // MARK: Snacks and the great outdoors

    /// A food bowl in front of the cat. The heap of kibble shrinks as `food` goes down.
    static func bowl(_ p: CatPose, _ c: GraphicsContext) {
        let kibble = [Color(red: 0.72, green: 0.45, blue: 0.22), Color(red: 0.58, green: 0.34, blue: 0.16), Color(red: 0.80, green: 0.55, blue: 0.30)]
        let heap = 4 + 13 * p.food
        CatRig.shape(CatRig.ellipse(100, 157, 74, heap * 2 + 4), kibble[0], c, line: 2.4)
        for i in 0..<9 { // the pieces on top
            let x = 72 + CGFloat(i) * 7, y = 157 - heap * 0.75 * CGFloat(sin(Double(i + 1) / 10 * .pi)) + CGFloat(i % 2) * 3
            c.fill(CatRig.ellipse(x, y, 8, 6), with: .color(kibble[i % 3]))
        }
        var body = Path()
        body.move(to: CGPoint(x: 58, y: 155))
        body.addLine(to: CGPoint(x: 142, y: 155))
        body.addQuadCurve(to: CGPoint(x: 132, y: 179), control: CGPoint(x: 141, y: 176))
        body.addLine(to: CGPoint(x: 68, y: 179))
        body.addQuadCurve(to: CGPoint(x: 58, y: 155), control: CGPoint(x: 59, y: 176))
        body.closeSubpath()
        CatRig.shape(body, Color(red: 0.36, green: 0.62, blue: 0.86), c)
        c.fill(Path(roundedRect: CGRect(x: 60, y: 155, width: 80, height: 6), cornerRadius: 3), with: .color(Color(red: 0.56, green: 0.78, blue: 0.95)))
        // A fish on the front, like the one on the book
        var fish = c
        fish.translateBy(x: 100, y: 169)
        fish.fill(CatRig.ellipse(-2, 0, 15, 8), with: .color(.white))
        var fin = Path()
        fin.move(to: CGPoint(x: 4, y: 0))
        fin.addLine(to: CGPoint(x: 11, y: -5))
        fin.addLine(to: CGPoint(x: 11, y: 5))
        fin.closeSubpath()
        fish.fill(fin, with: .color(.white))
    }

    /// A ladybug that crawls along the ground, or flies when `bugWings` is up.
    static func bug(_ p: CatPose, _ t: Double, _ outer: GraphicsContext) {
        var c = outer
        c.translateBy(x: p.bugAt.x, y: p.bugAt.y)
        if p.bugWings > 0 {
            let flap = 0.4 + 0.6 * CGFloat(abs(sin(t * 26)))
            for side in [CGFloat(-1), 1] {
                CatRig.shape(CatRig.ellipse(side * 8 * flap, -7, 9 * flap, 13), .white.opacity(0.75), CatRig.faded(c, p.bugWings), line: 1.4)
            }
        }
        c.fill(CatRig.ellipse(-6, 0, 6, 6), with: .color(Palette.line)) // head
        CatRig.shape(CatRig.ellipse(1, 0, 13, 10), Color(red: 0.88, green: 0.20, blue: 0.20), c, line: 1.8)
        c.stroke(Path { $0.move(to: CGPoint(x: 1, y: -5)); $0.addLine(to: CGPoint(x: 1, y: 5)) }, with: .color(Palette.line), lineWidth: 1.2)
        for (x, y) in [(CGFloat(-2), CGFloat(-2)), (4, -2), (-1, 2.5), (4, 2.5)] {
            c.fill(CatRig.ellipse(x, y, 2.6, 2.6), with: .color(Palette.line))
        }
    }

    /// A small tree on the left, for climbing. Drawn on the right, then mirrored.
    static func tree(_ t: Double, _ outer: GraphicsContext) {
        var c = outer
        c.translateBy(x: 220, y: 0)
        c.scaleBy(x: -1, y: 1)
        var trunk = Path()
        trunk.move(to: CGPoint(x: 171, y: 179))
        trunk.addLine(to: CGPoint(x: 175, y: 50))
        trunk.addLine(to: CGPoint(x: 189, y: 50))
        trunk.addLine(to: CGPoint(x: 194, y: 179))
        trunk.closeSubpath()
        CatRig.shape(trunk, Color(red: 0.62, green: 0.43, blue: 0.28), c)
        for y in [CGFloat(80), 112, 146] { // bark
            c.stroke(Path { $0.move(to: CGPoint(x: 178, y: y)); $0.addQuadCurve(to: CGPoint(x: 186, y: y + 6), control: CGPoint(x: 184, y: y)) },
                     with: .color(Palette.line.opacity(0.55)), style: StrokeStyle(lineWidth: 2, lineCap: .round))
        }
        let sway = CGFloat(sin(t * 1.3)) * 1.5
        var leaves = Path()
        for (x, y, r) in [(CGFloat(167), CGFloat(40), CGFloat(22)), (191, 36, 22), (181, 20, 20), (160, 22, 16), (198, 20, 13)] {
            leaves.addEllipse(in: CGRect(x: x - r + sway, y: y - r, width: r * 2, height: r * 2))
        }
        c.stroke(leaves, with: .color(Palette.line), lineWidth: CatRig.lineWidth * 2) // outer edge only
        c.fill(leaves, with: .color(Color(red: 0.45, green: 0.72, blue: 0.38)))
        c.fill(CatRig.ellipse(171 + sway, 30, 12, 8), with: .color(Color(red: 0.62, green: 0.84, blue: 0.52)))
        c.fill(CatRig.ellipse(193 + sway, 26, 10, 7), with: .color(Color(red: 0.62, green: 0.84, blue: 0.52)))
    }
}
